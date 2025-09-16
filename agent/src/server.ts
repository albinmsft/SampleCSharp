// agent/src/server.ts
import express from "express";
import {
  createAckEvent,
  createDoneEvent,
  createTextEvent,
  getUserMessage,
  verifyAndParseRequest
} from "@copilot-extensions/preview-sdk";

const app = express();

// Health endpoint (normal JSON is fine)
app.get("/health", (_req, res) => res.status(200).send("ok"));

/**
 * Copilot Chat endpoint (SSE)
 * - Use express.text() here so the body is a raw string for signature verification.
 * - We set SSE headers and write events created by the SDK.
 */
app.post("/chat", express.text({ type: "*/*" }), async (req, res) => {
  try {
    // GitHub/Copilot sends these headers on real agent calls
    const signature = req.header("github-public-key-signature") ?? "";
    const keyId = req.header("github-public-key-identifier") ?? "";
    // Optional: token can let the SDK fetch keys with auth if required
    const tokenForUser = req.header("x-github-token") ?? "";

    // Verify & parse the request (preferred API for v5.x)
    // - isValidRequest: boolean
    // - payload: parsed structure Copilot sends (messages, context, etc.)
    const { isValidRequest, payload } = await verifyAndParseRequest(
      req.body,                 // raw body as string
      signature,
      keyId,
      tokenForUser ? { token: tokenForUser } : undefined
    );

    if (!isValidRequest) {
      return res.status(401).send("invalid signature");
    }

    // Prepare SSE response
    res.setHeader("Content-Type", "text/event-stream; charset=utf-8");
    res.setHeader("Cache-Control", "no-cache, no-transform");
    res.setHeader("Connection", "keep-alive");

    // Always ACK first so Copilot shows the agent is working
    res.write(createAckEvent());

    // Extract the latest user message from the payload
    const userMsg = getUserMessage(payload)?.content ?? "(no message)";

    // Stream a few messages back to Copilot Chat
    res.write(createTextEvent("✅ SecureCopilot agent is live with SDK integration."));
    res.write(createTextEvent(`You said: ${userMsg}`));
    res.write(createTextEvent("Next: I will run analyzers & return results here (Phase C/D)."));

    // Finish stream
    res.end(createDoneEvent());
  } catch (err: any) {
    // If something goes wrong, make sure we end the SSE properly
    try { res.end(createDoneEvent()); } catch {}
    console.error("[securecopilot] error:", err?.message ?? err);
  }
});

const port = Number(process.env.PORT || 3000);
app.listen(port, () => {
  console.log(`[securecopilot] listening on http://localhost:${port}`);
});