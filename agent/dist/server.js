import express from "express";
import { verifyCopilotRequest, streamingResponse } from "@copilot-extensions/preview-sdk";
const app = express();
app.use(express.json());
app.get("/health", (_req, res) => res.status(200).send("ok"));
app.post("/chat", verifyCopilotRequest(), async (req, res) => {
    const { messages, repo, editorContext } = req.body ?? {};
    const summary = {
        messageCount: (messages ?? []).length,
        fileTargets: editorContext?.files?.map((f) => f.path) ?? []
    };
    return streamingResponse(res, [
        { type: "text", text: "👋 SecureCopilot at your service. Phase A is up and running." },
        { type: "text", text: `Files in context: ${summary.fileTargets.join(", ")}` }
    ]);
});
const port = Number(process.env.PORT || 3000);
app.listen(port, () => console.log(`[securecopilot] listening on http://localhost:${port}`));
