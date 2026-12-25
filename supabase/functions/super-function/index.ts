
import { createClient } from "npm:@supabase/supabase-js@2";
import { initializeApp, cert, getApps } from "npm:firebase-admin/app";
import { getAuth } from "npm:firebase-admin/auth";
import { getFirestore, FieldValue } from "npm:firebase-admin/firestore";

const PAYQ_CREATE_URL = "https://payq.cc/api/create-order";
const PAYQ_STATUS_URL = "https://payq.cc/api/check-order-status";
const PROJECT_ID = "rkaan-esports";

const PAYQ_TOKEN = Deno.env.get("PAYQ_API_TOKEN")!;
const WEBHOOK_SECRET = Deno.env.get("PAYQ_WEBHOOK_SECRET")!;
const SERVICE_ACCOUNT_RAW = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON")!;
const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;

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
      privateKey: serviceAccount.private_key.replace(/\\n/g, "\n"),
    }),
  });
}

const auth = getAuth();
const db = getFirestore();

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, content-type",
  "Access-Control-Allow-Methods": "POST, GET, OPTIONS",
};

function response(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function moneyToPaise(value: unknown): number {
  const n = Number(value);
  if (!Number.isFinite(n) || n < 1 || n > 100000) {
    throw new Error("Invalid amount. Minimum is ₹1.");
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

  return constantTimeEqual(calculated.toLowerCase(), receivedHash.toLowerCase());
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

async function createOrder(req: Request) {
  const user = await firebaseUser(req);
  const body = await req.json();

  const amountPaise = moneyToPaise(body.amount);
  const amount = (amountPaise / 100).toFixed(2);

  const userRef = db.collection("users").doc(user.uid);
  const userSnapshot = await userRef.get();

  if (!userSnapshot.exists) {
    return response({ error: "Player profile not found." }, 404);
  }

  const player = userSnapshot.data()!;
  const mobile = normalisePhone(player.phone);

  const random = crypto.randomUUID().replace(/-/g, "").slice(0, 12);
  const orderId = `RKAAN_${Date.now()}_${random}`;

  const functionUrl = `${SUPABASE_URL}/functions/v1/super-function`;
  const redirectUrl =
    `${functionUrl}?action=return&order_id=${encodeURIComponent(orderId)}`;

  const orderRef = db.collection("payq_orders").doc(orderId);

  await orderRef.create({
    userId: user.uid,
    orderId,
    amount,
    amountPaise,
    customerMobile: mobile,
    status: "PENDING",
    credited: false,
    createdAt: FieldValue.serverTimestamp(),
  });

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
    await orderRef.update({
      status: "CREATE_FAILED",
      failureMessage: String(result.message ?? "PayQ order creation failed"),
    });
    return response({ error: "Could not create payment order." }, 502);
  }

  await orderRef.update({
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

  const orderRef = db.collection("payq_orders").doc(orderId);
  const order = await orderRef.get();

  if (!order.exists || order.data()?.userId !== user.uid) {
    return response({ error: "Order not found." }, 404);
  }

  const data = order.data()!;

  if (data.credited === true) {
    return response({ success: true, status: "COMPLETED" });
  }

  const result = await payqStatus(orderId);
  const txn = result?.result;

  return response({
    success: true,
    status: String(txn?.txnStatus ?? result?.status ?? "PENDING"),
    credited: false,
    message: "Wallet credit is processed only after verified webhook confirmation.",
  });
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

  const orderRef = db.collection("payq_orders").doc(orderId);
  const orderSnapshot = await orderRef.get();

  if (!orderSnapshot.exists) {
    return response({ status: "unknown_order" }, 404);
  }

  const order = orderSnapshot.data()!;

  if (order.credited === true) {
    return response({ status: "success", duplicate: true });
  }

  const webhookAmount = moneyToPaise(params.get("amount"));
  const webhookMobile = normalisePhone(params.get("customer_mobile"));

  if (
    webhookAmount !== order.amountPaise ||
    webhookMobile !== order.customerMobile
  ) {
    await orderRef.update({
      status: "MISMATCH",
      mismatchAt: FieldValue.serverTimestamp(),
    });
    return response({ status: "payment_mismatch" }, 400);
  }

  // Independently ask PayQ to confirm the order.
  const verified = await payqStatus(orderId);
  const txn = verified?.result;

  if (
    String(txn?.txnStatus ?? "").toUpperCase() !== "COMPLETED" ||
    String(txn?.status ?? "").toUpperCase() !== "SUCCESS" ||
    moneyToPaise(txn?.amount) !== order.amountPaise
  ) {
    return response({ status: "payment_not_confirmed" }, 409);
  }

  const userRef = db.collection("users").doc(order.userId);
  const transactionRef = db.collection("wallet_transactions").doc(
    `PAYQ_${orderId}`,
  );

  await db.runTransaction(async (transaction) => {
    const freshOrder = await transaction.get(orderRef);
    const freshUser = await transaction.get(userRef);
    const existingPayment = await transaction.get(transactionRef);

    if (!freshOrder.exists || !freshUser.exists) {
      throw new Error("Order or player account not found.");
    }

    if (freshOrder.data()?.credited === true || existingPayment.exists) {
      return;
    }

    const userData = freshUser.data()!;
    const before = Number(userData.walletBalance ?? 0);
    const after = before + order.amountPaise / 100;

    transaction.update(userRef, {
      walletBalance: after,
      walletUpdatedAt: FieldValue.serverTimestamp(),
      lastWalletTransactionId: transactionRef.id,
    });

    transaction.create(transactionRef, {
      userId: order.userId,
      amount: order.amountPaise / 100,
      type: "CREDIT",
      reason: "PayQ wallet top-up",
      balanceBefore: before,
      balanceAfter: after,
      adminUid: "PAYQ_SYSTEM",
      createdAt: FieldValue.serverTimestamp(),
      paymentProvider: "PAYQ",
      orderId,
      utr: params.get("utr") ?? txn?.utr ?? null,
    });

    transaction.update(orderRef, {
      status: "COMPLETED",
      credited: true,
      utr: params.get("utr") ?? txn?.utr ?? null,
      completedAt: FieldValue.serverTimestamp(),
    });
  });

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
    if (action === "check-order") return await checkOrder(req);
    if (action === "webhook") return await handleWebhook(req);

    return response({ error: "Unknown action." }, 404);
  } catch (error) {
    console.error("PayQ function error:", error);
    return response({ error: "Request could not be completed." }, 400);
  }
});
a
