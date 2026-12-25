import { initializeApp, cert, getApps } from "npm:firebase-admin/app";
import { getAuth } from "npm:firebase-admin/auth";

const PAYQ_CREATE_URL = "https://payq.cc/api/create-order";
const PAYQ_STATUS_URL = "https://payq.cc/api/check-order-status";
const PROJECT_ID = "rkaan-esports";
const DATABASE_ID = "(default)";

const PAYQ_TOKEN = Deno.env.get("PAYQ_API_TOKEN") ?? "";
const WEBHOOK_SECRET = Deno.env.get("PAYQ_WEBHOOK_SECRET") ?? "";
const SERVICE_ACCOUNT_RAW = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";

if (!PAYQ_TOKEN || !WEBHOOK_SECRET || !SERVICE_ACCOUNT_RAW || !SUPABASE_URL) {
  throw new Error("Required backend secrets are missing.");
}

const serviceAccount = JSON.parse(SERVICE_ACCOUNT_RAW);

if (serviceAccount.project_id !== PROJECT_ID) {
  throw new Error("Firebase project ID mismatch.");
}

if (getApps().length === 0) {
  initializeApp({
    credential: cert({
      projectId: serviceAccount.project_id,
      clientEmail: serviceAccount.client_email,
      privateKey: String(serviceAccount.private_key).replace(/\\n/g, "\n"),
    }),
  });
}

const auth = getAuth();

const FIRESTORE_ROOT =
  `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/${DATABASE_ID}/documents`;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, content-type, apikey",
  "Access-Control-Allow-Methods": "POST, GET, OPTIONS",
};

function response(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function encodeBase64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}

function stringToBase64Url(value: string): string {
  return encodeBase64Url(new TextEncoder().encode(value));
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const clean = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s/g, "");
  const binary = atob(clean);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

let cachedAccessToken = "";
let cachedAccessTokenExpiry = 0;

async function getGoogleAccessToken(): Promise<string> {
  if (cachedAccessToken && Date.now() < cachedAccessTokenExpiry - 60_000) {
    return cachedAccessToken;
  }

  const now = Math.floor(Date.now() / 1000);
  const header = stringToBase64Url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = stringToBase64Url(JSON.stringify({
    iss: serviceAccount.client_email,
    scope: "https://www.googleapis.com/auth/datastore",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const unsigned = `${header}.${claim}`;

  const privateKey = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(String(serviceAccount.private_key).replace(/\\n/g, "\n")),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );

  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    privateKey,
    new TextEncoder().encode(unsigned),
  );

  const assertion = `${unsigned}.${encodeBase64Url(new Uint8Array(signature))}`;

  const tokenResponse = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });

  const tokenBody = await tokenResponse.json();

  if (!tokenResponse.ok || !tokenBody.access_token) {
    console.error("Google OAuth token exchange failed:", tokenBody);
    throw new Error("Could not authenticate with Google Firestore.");
  }

  cachedAccessToken = String(tokenBody.access_token);
  cachedAccessTokenExpiry =
    Date.now() + Number(tokenBody.expires_in ?? 3600) * 1000;

  return cachedAccessToken;
}

type FireValue =
  | { stringValue: string }
  | { booleanValue: boolean }
  | { integerValue: string }
  | { doubleValue: number }
  | { timestampValue: string }
  | { nullValue: null }
  | { mapValue: { fields: Record<string, FireValue> } };

function toFirestoreValue(value: unknown): FireValue {
  if (value === null || value === undefined) return { nullValue: null };
  if (typeof value === "string") return { stringValue: value };
  if (typeof value === "boolean") return { booleanValue: value };
  if (typeof value === "number") {
    return Number.isInteger(value)
      ? { integerValue: String(value) }
      : { doubleValue: value };
  }
  if (value instanceof Date) return { timestampValue: value.toISOString() };
  if (Array.isArray(value)) {
    return {
      mapValue: {
        fields: Object.fromEntries(
          value.map((item, index) => [String(index), toFirestoreValue(item)]),
        ),
      },
    };
  }
  if (typeof value === "object") {
    return {
      mapValue: {
        fields: Object.fromEntries(
          Object.entries(value as Record<string, unknown>)
            .map(([key, item]) => [key, toFirestoreValue(item)]),
        ),
      },
    };
  }
  return { stringValue: String(value) };
}

function fromFirestoreValue(value: any): any {
  if (!value || typeof value !== "object") return null;
  if ("stringValue" in value) return value.stringValue;
  if ("booleanValue" in value) return value.booleanValue;
  if ("integerValue" in value) return Number(value.integerValue);
  if ("doubleValue" in value) return Number(value.doubleValue);
  if ("timestampValue" in value) return value.timestampValue;
  if ("nullValue" in value) return null;
  if ("mapValue" in value) {
    const fields = value.mapValue?.fields ?? {};
    return Object.fromEntries(
      Object.entries(fields).map(([key, item]) => [
        key,
        fromFirestoreValue(item),
      ]),
    );
  }
  return null;
}

function decodeDocument(document: any): Record<string, any> {
  const fields = document?.fields ?? {};
  return Object.fromEntries(
    Object.entries(fields).map(([key, value]) => [
      key,
      fromFirestoreValue(value),
    ]),
  );
}

function documentName(collection: string, id: string): string {
  // Firestore write/transaction resource names must NOT include https://.../v1/.
  return `projects/${PROJECT_ID}/databases/${DATABASE_ID}/documents/${collection}/${encodeURIComponent(id)}`;
}

async function firestoreRequest(
  path: string,
  init: RequestInit = {},
): Promise<any> {
  const token = await getGoogleAccessToken();
  const result = await fetch(`${FIRESTORE_ROOT}${path}`, {
    ...init,
    headers: {
      "Authorization": `Bearer ${token}`,
      "Content-Type": "application/json",
      ...(init.headers ?? {}),
    },
  });

  const text = await result.text();
  let data: any = {};
  try {
    data = text ? JSON.parse(text) : {};
  } catch {
    data = { message: text };
  }

  if (!result.ok) {
    console.error("Firestore REST request failed:", result.status, data);
    throw new Error(`Firestore request failed (${result.status}).`);
  }

  return data;
}

async function getDocument(collection: string, id: string) {
  const url = `${FIRESTORE_ROOT}/${collection}/${encodeURIComponent(id)}`;
  const token = await getGoogleAccessToken();
  const result = await fetch(url, {
    headers: { Authorization: `Bearer ${token}` },
  });

  if (result.status === 404) return null;

  const text = await result.text();
  let data: any = {};
  try {
    data = text ? JSON.parse(text) : {};
  } catch {
    throw new Error("Invalid response from Firestore.");
  }

  if (!result.ok) {
    console.error("Firestore read failed:", result.status, data);
    throw new Error(`Firestore read failed (${result.status}).`);
  }

  return { name: data.name, fields: decodeDocument(data) };
}

async function writeDocument(
  collection: string,
  id: string,
  fields: Record<string, unknown>,
  createOnly = false,
) {
  const name = documentName(collection, id);
  const firestoreFields = Object.fromEntries(
    Object.entries(fields).map(([key, value]) => [
      key,
      toFirestoreValue(value),
    ]),
  );

  const body: any = {
    writes: [{
      update: { name, fields: firestoreFields },
      updateMask: { fieldPaths: Object.keys(fields) },
    }],
  };

  if (createOnly) body.writes[0].currentDocument = { exists: false };

  await firestoreRequest(":commit", {
    method: "POST",
    body: JSON.stringify(body),
  });
}

function moneyToPaise(value: unknown): number {
  const n = Number(value);
  if (!Number.isFinite(n) || n < 15 || n > 100000) {
    throw new Error("Invalid amount. Minimum is ₹15.");
  }
  return Math.round(n * 100);
}

function normalisePhone(value: unknown): string {
  let phone = String(value ?? "").replace(/\D/g, "");
  if (phone.length === 12 && phone.startsWith("91")) {
    phone = phone.slice(2);
  }
  if (phone.length !== 10) {
    throw new Error("A valid registered 10-digit mobile number is required.");
  }
  return phone;
}

function phpEncode(value: string): string {
  return encodeURIComponent(value)
    .replace(/[!'()*~]/g, (c) =>
      "%" + c.charCodeAt(0).toString(16).toUpperCase()
    )
    .replace(/%20/g, "+");
}

function constantTimeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let result = 0;
  for (let i = 0; i < a.length; i++) {
    result |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return result === 0;
}

async function verifyPayqHash(
  entries: [string, string][],
  receivedHash: string,
): Promise<boolean> {
  const canonical = entries
    .filter(([key]) => key !== "hash")
    .map(([key, value]) => `${phpEncode(key)}=${phpEncode(value)}`)
    .join("&");

  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(WEBHOOK_SECRET),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );

  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(canonical),
  );

  const calculated = Array.from(new Uint8Array(signature))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");

  return constantTimeEqual(
    calculated.toLowerCase(),
    receivedHash.toLowerCase(),
  );
}

async function firebaseUser(req: Request) {
  const header = req.headers.get("Authorization") ?? "";
  const match = header.match(/^Bearer\s+(.+)$/i);
  if (!match) throw new Error("Firebase login required.");
  return await auth.verifyIdToken(match[1], true);
}

async function payqStatus(orderId: string) {
  const form = new URLSearchParams({
    user_token: PAYQ_TOKEN,
    order_id: orderId,
  });

  const res = await fetch(PAYQ_STATUS_URL, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: form,
  });

  if (!res.ok) throw new Error("PayQ status service unavailable.");
  return await res.json();
}


function parseEntryFee(value: unknown): number {
  if (typeof value === "number") {
    if (!Number.isFinite(value) || value < 0) {
      throw new Error("INVALID_ENTRY_FEE");
    }
    return Math.round(value * 100);
  }

  const cleaned = String(value ?? "").replace(/,/g, "").replace(/[^\d.-]/g, "");
  if (!cleaned) throw new Error("INVALID_ENTRY_FEE");
  const amount = Number(cleaned);
  if (!Number.isFinite(amount) || amount < 0) {
    throw new Error("INVALID_ENTRY_FEE");
  }
  return Math.round(amount * 100);
}

class JoinTournamentError extends Error {
  constructor(public code: string, message: string) {
    super(message);
  }
}

async function joinTournament(req: Request) {
  const firebase = await firebaseUser(req);
  const body = await req.json();
  const tournamentId = String(body.tournamentId ?? "").trim();
  const username = String(body.username ?? "").trim();
  const characterId = String(body.characterId ?? "").trim();

  if (!tournamentId || tournamentId.includes("/") ||
    !username || username.length > 30 ||
    !/^\d{5,20}$/.test(characterId)) {
    return response({ error: "Invalid tournament or player details." }, 400);
  }

  const registrationId = `${firebase.uid}_${tournamentId}`;
  const walletTransactionId = `TOURNAMENT_${firebase.uid}_${tournamentId}`;

  const tournamentName = documentName("tournaments", tournamentId);
  const userName = documentName("users", firebase.uid);
  const registrationName = documentName(
    "tournament_registrations",
    registrationId,
  );
  const walletTransactionName = documentName(
    "wallet_transactions",
    walletTransactionId,
  );

  const transaction = await beginFirestoreTransaction();

  try {
    const docs = await batchGetDocuments(
      [tournamentName, userName, registrationName, walletTransactionName],
      transaction,
    );

    const tournamentDoc = docs.get(tournamentName);
    const userDoc = docs.get(userName);
    const registrationDoc = docs.get(registrationName);
    const walletTransactionDoc = docs.get(walletTransactionName);

    if (!tournamentDoc) {
      throw new JoinTournamentError(
        "TOURNAMENT_CLOSED",
        "This tournament is no longer available.",
      );
    }
    if (!userDoc) {
      throw new JoinTournamentError(
        "ACCOUNT_NOT_ACTIVE",
        "Player profile not found.",
      );
    }
    if (registrationDoc || walletTransactionDoc) {
      throw new JoinTournamentError(
        "ALREADY_REGISTERED",
        "You have already registered for this tournament.",
      );
    }

    const tournament = decodeDocument(tournamentDoc);
    const profile = decodeDocument(userDoc);

    if (String(profile.accountStatus ?? "Active") !== "Active") {
      throw new JoinTournamentError(
        "ACCOUNT_NOT_ACTIVE",
        "Your account is not active.",
      );
    }

    let mobile = "";
    try {
      mobile = normalisePhone(
        profile.phone ?? profile.mobile ?? profile.phoneNumber,
      );
    } catch (_) {
      throw new JoinTournamentError(
        "PHONE_NUMBER_MISSING",
        "A valid registered mobile number is required in your player profile.",
      );
    }

    const status = String(tournament.status ?? "").toLowerCase();
    if (status !== "open") {
      throw new JoinTournamentError(
        "TOURNAMENT_CLOSED",
        "This tournament is no longer accepting registrations.",
      );
    }

    const joinedCount = Number(tournament.joinedCount ?? 0);
    const maxParticipants = Number(tournament.maxParticipants ?? 0);
    if (!Number.isFinite(joinedCount) || !Number.isFinite(maxParticipants) ||
      maxParticipants <= 0 || joinedCount >= maxParticipants) {
      throw new JoinTournamentError(
        "TOURNAMENT_FULL",
        "All tournament slots have been taken.",
      );
    }

    // Entry fee comes only from the tournament document, never the app request.
    const feePaise = parseEntryFee(tournament.entryFee);
    const balancePaise = Math.round(Number(profile.walletBalance ?? 0) * 100);
    if (!Number.isFinite(balancePaise) || balancePaise < feePaise) {
      throw new JoinTournamentError(
        "INSUFFICIENT_BALANCE",
        "Your wallet balance is insufficient for this entry fee.",
      );
    }

    const fee = feePaise / 100;
    const balanceBefore = balancePaise / 100;
    const balanceAfter = (balancePaise - feePaise) / 100;
    const now = new Date();

    const savedTournamentName = String(
      tournament.tournamentName ?? tournament.name ?? tournament.title ??
        body.tournamentName ?? "Tournament",
    );
    const savedMode = String(tournament.mode ?? body.mode ?? "");
    const savedMapName = String(tournament.mapName ?? body.mapName ?? "");
    const prizePool = tournament.prizePool ?? body.prizePool ?? "Not specified";

    const writes = [
      {
        update: {
          name: userName,
          fields: {
            walletBalance: toFirestoreValue(balanceAfter),
            walletUpdatedAt: toFirestoreValue(now),
            lastWalletTransactionId: toFirestoreValue(walletTransactionId),
          },
        },
        updateMask: {
          fieldPaths: [
            "walletBalance",
            "walletUpdatedAt",
            "lastWalletTransactionId",
          ],
        },
      },
      {
        update: {
          name: registrationName,
          fields: Object.fromEntries(
            Object.entries({
              userId: firebase.uid,
              tournamentId,
              email: firebase.email ?? "",
              tournamentName: savedTournamentName,
              mode: savedMode,
              mapName: savedMapName,
              entryFee: fee,
              prizePool: String(prizePool),
              username,
              characterId,
              mobile,
              status: "Registered",
              registeredAt: now,
            }).map(([key, value]) => [key, toFirestoreValue(value)]),
          ),
        },
        currentDocument: { exists: false },
      },
      {
        update: {
          name: walletTransactionName,
          fields: Object.fromEntries(
            Object.entries({
              userId: firebase.uid,
              amount: fee,
              type: "DEBIT",
              reason: "Tournament Entry",
              description: `Entry fee for ${savedTournamentName}`,
              tournamentId,
              tournamentName: savedTournamentName,
              balanceBefore,
              balanceAfter,
              createdAt: now,
              status: "COMPLETED",
            }).map(([key, value]) => [key, toFirestoreValue(value)]),
          ),
        },
        currentDocument: { exists: false },
      },
      {
        update: {
          name: tournamentName,
          fields: {
            joinedCount: toFirestoreValue(joinedCount + 1),
            updatedAt: toFirestoreValue(now),
          },
        },
        updateMask: { fieldPaths: ["joinedCount", "updatedAt"] },
      },
    ];

    const token = await getGoogleAccessToken();
    const commitResponse = await fetch(`${FIRESTORE_ROOT}:commit`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ transaction, writes }),
    });
    const commitText = await commitResponse.text();
    if (!commitResponse.ok) {
      console.error(
        "Tournament registration commit failed:",
        commitResponse.status,
        commitText,
      );
      if (commitResponse.status === 409 || commitResponse.status === 412) {
        throw new JoinTournamentError(
          "ALREADY_REGISTERED",
          "This registration was already processed. Please check your registrations.",
        );
      }
      throw new Error("Could not save tournament registration.");
    }

    return response({
      success: true,
      tournamentId,
      tournamentName: savedTournamentName,
      entryFee: fee,
      balanceBefore,
      balanceAfter,
      prizePool: String(prizePool),
      message: "Registration completed and entry fee deducted.",
    });
  } catch (error) {
    try {
      await firestoreRequest(":rollback", {
        method: "POST",
        body: JSON.stringify({ transaction }),
      });
    } catch (_) {
      // The transaction may already have committed or expired.
    }
    if (error instanceof JoinTournamentError) {
      const status = error.code === "ALREADY_REGISTERED" ? 409 :
        error.code === "INSUFFICIENT_BALANCE" ? 402 :
        error.code === "TOURNAMENT_FULL" ? 409 :
        error.code === "TOURNAMENT_CLOSED" ? 409 : 403;
      return response({ error: error.message, code: error.code }, status);
    }
    throw error;
  }
}

async function createOrder(req: Request) {
  const user = await firebaseUser(req);
  const body = await req.json();
  const amountPaise = moneyToPaise(body.amount);
  const amount = (amountPaise / 100).toFixed(2);

  const userSnapshot = await getDocument("users", user.uid);
  if (!userSnapshot) {
    return response({ error: "Player profile not found." }, 404);
  }

  const mobile = normalisePhone(userSnapshot.fields.phone);
  const random = crypto.randomUUID().replace(/-/g, "").slice(0, 12);
  const orderId = `RKAAN_${Date.now()}_${random}`;

  // Dashboard shows the deployed function URL path as /super-function.
  const functionUrl = `${SUPABASE_URL}/functions/v1/super-function`;
  const redirectUrl =
    `${functionUrl}?action=return&order_id=${encodeURIComponent(orderId)}`;

  const orderFields = {
    userId: user.uid,
    orderId,
    amount,
    amountPaise,
    customerMobile: mobile,
    status: "PENDING",
    credited: false,
    createdAt: new Date(),
  };

  await writeDocument("payq_orders", orderId, orderFields, true);

  const form = new URLSearchParams({
    customer_mobile: mobile,
    user_token: PAYQ_TOKEN,
    amount,
    order_id: orderId,
    redirect_url: redirectUrl,
    remark1: "RKAAN ESPORTS wallet top-up",
    remark2: user.uid,
  });

  const payqResponse = await fetch(PAYQ_CREATE_URL, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: form,
  });

  const result = await payqResponse.json();

  if (!payqResponse.ok || result.status !== true ||
    !result.result?.payment_url) {
    await writeDocument("payq_orders", orderId, {
      status: "CREATE_FAILED",
      failureMessage: String(result.message ?? "PayQ order creation failed"),
    });
    return response({ error: "Could not create payment order." }, 502);
  }

  await writeDocument("payq_orders", orderId, {
    payqOrderId: String(result.result.orderId ?? orderId),
    paymentUrl: result.result.payment_url,
  });

  return response({
    success: true,
    order_id: orderId,
    payment_url: result.result.payment_url,
    amount,
  });
}

async function checkOrder(req: Request) {
  const user = await firebaseUser(req);
  const body = await req.json();
  const orderId = String(body.order_id ?? "");

  if (!/^RKAAN_[A-Za-z0-9_]+$/.test(orderId)) {
    return response({ error: "Invalid order ID." }, 400);
  }

  const order = await getDocument("payq_orders", orderId);
  if (!order || order.fields.userId !== user.uid) {
    return response({ error: "Order not found." }, 404);
  }

  if (order.fields.credited === true) {
    return response({ success: true, status: "COMPLETED", credited: true });
  }

  // Verify directly with PayQ as a fallback when the webhook is delayed or
  // not delivered. Never trust the browser return page or client-supplied amount.
  const verified = await payqStatus(orderId);
  const txn = verified?.result;
  const verifiedStatus = String(txn?.status ?? "").toUpperCase();
  const verifiedTxnStatus = String(txn?.txnStatus ?? "").toUpperCase();
  const verifiedAmountPaise = moneyToPaise(txn?.amount);

  if (
    verifiedStatus === "SUCCESS" &&
    verifiedTxnStatus === "COMPLETED" &&
    verifiedAmountPaise === Number(order.fields.amountPaise)
  ) {
    const utr = txn?.utr ? String(txn.utr) : null;
    await commitWalletCredit(orderId, order.fields, utr);
    return response({
      success: true,
      status: "COMPLETED",
      credited: true,
      message: "Payment verified and wallet credited.",
    });
  }

  return response({
    success: true,
    status: verifiedTxnStatus || verifiedStatus || "PENDING",
    credited: false,
    message: "PayQ has not yet returned a verified completed payment for this order.",
  });
}

async function beginFirestoreTransaction(): Promise<string> {
  const result = await firestoreRequest(":beginTransaction", {
    method: "POST",
    body: JSON.stringify({ options: { readWrite: {} } }),
  });
  if (!result.transaction) throw new Error("Could not begin wallet transaction.");
  return result.transaction;
}

async function batchGetDocuments(
  names: string[],
  transaction: string,
): Promise<Map<string, any>> {
  const token = await getGoogleAccessToken();
  const result = await fetch(`${FIRESTORE_ROOT}:batchGet`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ documents: names, transaction }),
  });

  const text = await result.text();
  if (!result.ok) {
    console.error("Firestore batchGet failed:", result.status, text);
    throw new Error(`Firestore transaction read failed (${result.status}).`);
  }

  const map = new Map<string, any>();

  const addBatchGetItem = (item: any) => {
    if (!item || typeof item !== "object") return;
    if (item.found?.name) map.set(item.found.name, item.found);
    if (typeof item.missing === "string") map.set(item.missing, null);
  };

  // Firestore batchGet may return a JSON array/object or newline-delimited
  // JSON objects. Parse the complete response first, then try NDJSON.
  try {
    const parsed = JSON.parse(text);
    if (Array.isArray(parsed)) {
      for (const item of parsed) addBatchGetItem(item);
    } else if (parsed && typeof parsed === "object") {
      addBatchGetItem(parsed);
    }
    return map;
  } catch (_) {
    // Fall through to newline-delimited JSON parsing.
  }

  for (const line of text.split(/\r?\n/).filter((item) => item.trim())) {
    try {
      addBatchGetItem(JSON.parse(line));
    } catch (_) {
      console.error(
        "Could not parse Firestore batchGet response line:",
        line.slice(0, 300),
      );
      throw new Error("Firestore returned an unreadable batch response.");
    }
  }

  return map;
}

async function commitWalletCredit(
  orderId: string,
  order: Record<string, any>,
  utr: string | null,
) {
  const transactionId = `PAYQ_${orderId}`;
  const orderName = documentName("payq_orders", orderId);
  const userName = documentName("users", String(order.userId));
  const transactionName = documentName("wallet_transactions", transactionId);

  const transaction = await beginFirestoreTransaction();

  try {
    const documents = await batchGetDocuments(
      [orderName, userName, transactionName],
      transaction,
    );

    const freshOrder = documents.get(orderName);
    const freshUser = documents.get(userName);
    const existingPayment = documents.get(transactionName);

    if (!freshOrder || !freshUser) {
      throw new Error("Order or player account not found.");
    }

    const freshOrderFields = decodeDocument(freshOrder);
    if (freshOrderFields.credited === true || existingPayment) {
      await firestoreRequest(":rollback", {
        method: "POST",
        body: JSON.stringify({ transaction }),
      });
      return;
    }

    const userData = decodeDocument(freshUser);
    const before = Number(userData.walletBalance ?? 0);
    const amount = Number(order.amountPaise) / 100;
    const after = before + amount;
    const now = new Date().toISOString();

    const writes = [
      {
        update: {
          name: userName,
          fields: {
            walletBalance: toFirestoreValue(after),
            walletUpdatedAt: toFirestoreValue(now),
            lastWalletTransactionId: toFirestoreValue(transactionId),
          },
        },
        updateMask: {
          fieldPaths: [
            "walletBalance",
            "walletUpdatedAt",
            "lastWalletTransactionId",
          ],
        },
      },
      {
        update: {
          name: transactionName,
          fields: {
            userId: toFirestoreValue(order.userId),
            amount: toFirestoreValue(amount),
            type: toFirestoreValue("CREDIT"),
            reason: toFirestoreValue("PayQ wallet top-up"),
            balanceBefore: toFirestoreValue(before),
            balanceAfter: toFirestoreValue(after),
            adminUid: toFirestoreValue("PAYQ_SYSTEM"),
            createdAt: toFirestoreValue(now),
            paymentProvider: toFirestoreValue("PAYQ"),
            orderId: toFirestoreValue(orderId),
            utr: toFirestoreValue(utr),
          },
        },
        currentDocument: { exists: false },
      },
      {
        update: {
          name: orderName,
          fields: {
            status: toFirestoreValue("COMPLETED"),
            credited: toFirestoreValue(true),
            utr: toFirestoreValue(utr),
            completedAt: toFirestoreValue(now),
          },
        },
        updateMask: {
          fieldPaths: ["status", "credited", "utr", "completedAt"],
        },
      },
    ];

    const token = await getGoogleAccessToken();
    const commitResponse = await fetch(`${FIRESTORE_ROOT}:commit`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ transaction, writes }),
    });

    const commitText = await commitResponse.text();
    if (!commitResponse.ok) {
      console.error("Firestore wallet commit failed:", commitResponse.status, commitText);
      throw new Error("Could not complete wallet credit transaction.");
    }
  } catch (error) {
    try {
      await firestoreRequest(":rollback", {
        method: "POST",
        body: JSON.stringify({ transaction }),
      });
    } catch (_) {
      // The transaction may already have expired or committed.
    }
    throw error;
  }
}

async function handleWebhook(req: Request) {
  const raw = await req.text();
  const params = new URLSearchParams(raw);
  const entries = Array.from(params.entries());
  const receivedHash = params.get("hash") ?? "";

  if (!receivedHash || !(await verifyPayqHash(entries, receivedHash))) {
    return response({ status: "invalid_signature" }, 401);
  }

  const orderId = params.get("order_id") ?? "";
  const webhookStatus = (params.get("status") ?? "").toUpperCase();

  if (!/^RKAAN_[A-Za-z0-9_]+$/.test(orderId)) {
    return response({ status: "invalid_order" }, 400);
  }
  if (webhookStatus !== "SUCCESS") {
    return response({ status: "ignored" });
  }

  const orderSnapshot = await getDocument("payq_orders", orderId);
  if (!orderSnapshot) return response({ status: "unknown_order" }, 404);

  const order = orderSnapshot.fields;
  if (order.credited === true) {
    return response({ status: "success", duplicate: true });
  }

  const webhookAmount = moneyToPaise(params.get("amount"));
  const webhookMobile = normalisePhone(params.get("customer_mobile"));

  if (
    webhookAmount !== Number(order.amountPaise) ||
    webhookMobile !== order.customerMobile
  ) {
    await writeDocument("payq_orders", orderId, {
      status: "MISMATCH",
      mismatchAt: new Date(),
    });
    return response({ status: "payment_mismatch" }, 400);
  }

  const verified = await payqStatus(orderId);
  const txn = verified?.result;

  if (
    String(txn?.txnStatus ?? "").toUpperCase() !== "COMPLETED" ||
    String(txn?.status ?? "").toUpperCase() !== "SUCCESS" ||
    moneyToPaise(txn?.amount) !== Number(order.amountPaise)
  ) {
    return response({ status: "payment_not_confirmed" }, 409);
  }

  const utr = params.get("utr") ?? txn?.utr ?? null;
  await commitWalletCredit(orderId, order, utr);

  return response({ status: "success" });
}

function returnPage(orderId: string) {
  const safeId = orderId.replace(/[<>&"']/g, "");
  return new Response(
    `<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1"><title>RKAAN ESPORTS</title></head><body style="background:#090909;color:white;font-family:Arial;text-align:center;padding:50px 18px"><h2>RKAAN ESPORTS</h2><p>Payment return received.</p><p>Your wallet is updated only after PayQ payment verification.</p><p>Return to the RKAAN ESPORTS app and refresh your wallet.</p><small>Order: ${safeId}</small></body></html>`,
    { headers: { "Content-Type": "text/html; charset=utf-8" } },
  );
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const url = new URL(req.url);
    const action = url.searchParams.get("action") ?? "";

    if (req.method === "GET" && action === "return") {
      return returnPage(url.searchParams.get("order_id") ?? "");
    }

    if (req.method !== "POST") {
      return response({ error: "Method not allowed." }, 405);
    }

    if (action === "create-order") return await createOrder(req);
    if (action === "join-tournament") return await joinTournament(req);
    if (action === "check-order") return await checkOrder(req);
    if (action === "webhook") return await handleWebhook(req);

    return response({ error: "Unknown action." }, 404);
  } catch (error) {
    console.error("PayQ function error:", error);
    return response({
      error: error instanceof Error
        ? error.message
        : "Request could not be completed.",
    }, 400);
  }
});
