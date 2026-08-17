# StudyFlow AI — backend

The Flutter app never talks to a model vendor directly and contains **no
provider API key**. Anything shipped in an APK can be extracted in minutes, so
the key lives only in a serverless function you control.

```
Flutter app ──HTTPS──▶ Cloud Function ──▶ Model provider
   (Firebase ID token)   (holds the key,
                          enforces quotas)
```

## Contract

The app's `RemoteAiService` expects three endpoints. Each returns JSON that is
put through `AiValidation` on the client before any of it renders.

### `POST /plan`

Request (`PlanRequest.toJson()`):

```json
{
  "examName": "MDCAT 2026",
  "examType": "MDCAT",
  "examDate": "2026-09-01T00:00:00.000",
  "startDate": "2026-08-14T00:00:00.000",
  "dailyMinutes": 180,
  "intensity": "balanced",
  "subjects": [
    {"id": "sub_x", "name": "Biology", "difficulty": "hard", "confidence": 0.35}
  ]
}
```

Response:

```json
{
  "data": {
    "strategy": "One paragraph explaining the approach.",
    "dailyGoalMinutes": 180,
    "tasks": [
      {
        "dayOffset": 0,
        "subject": "Biology",
        "topic": "Cell Structure",
        "startMinutes": 540,
        "durationMinutes": 45,
        "kind": "focus"
      }
    ]
  }
}
```

`dayOffset` is relative to `startDate` — the model never reasons about
calendars, the app resolves real dates. `startMinutes` is minutes past
midnight. `kind` is one of `focus | revision | practice | mock | rest`.

### `POST /quiz`

```json
{"subject": "Biology", "topic": "", "count": 10, "difficulty": "medium"}
```

```json
{
  "data": {
    "questions": [
      {
        "prompt": "Which organelle synthesises ATP?",
        "options": ["Ribosome", "Mitochondrion", "Golgi", "Lysosome"],
        "correctIndex": 1,
        "explanation": "Why this is right and the others are not.",
        "topic": "Cell Structure"
      }
    ]
  }
}
```

### `POST /explain`

```json
{"subject": "Biology", "question": "...", "correctAnswer": "...", "chosenAnswer": "..."}
```

```json
{"data": {"explanation": "Two or three sentences, exam-focused."}}
```

## Client-side validation (already implemented)

`lib/core/services/ai/ai_validation.dart` rejects or repairs:

- tasks outside the plan window, or more than 12 per day
- blocks shorter than 15 or longer than 120 minutes (clamped)
- start times before 05:00 or after 23:00
- overlapping blocks (pushed apart)
- subject names that don't match the user's subjects (snapped by case, else kept)
- quiz questions with a `correctIndex` out of range, duplicate options, empty
  options, or a missing explanation
- duplicate question prompts
- explanations that are empty, fenced in markdown, or runaway-long

If more than half the tasks fail validation the whole response is rejected and
the app falls back to the on-device planner. This is why `MockAiService` emits
the same JSON contract — the production path is exercised from day one.

## Reference implementation

Firebase Cloud Functions v2, using Claude. Deploy with `firebase deploy --only functions`.

```ts
// functions/src/index.ts
import { onRequest } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import { getAuth } from "firebase-admin/auth";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import Anthropic from "@anthropic-ai/sdk";
import { initializeApp } from "firebase-admin/app";

initializeApp();
const ANTHROPIC_KEY = defineSecret("ANTHROPIC_API_KEY");

const FREE_LIMITS: Record<string, number> = { plan: 2, quiz: 3, explanation: 5 };

async function authorise(req: any, feature: string) {
  const header = req.get("Authorization") ?? "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : null;
  if (!token) throw { status: 401, message: "missing token" };

  const { uid } = await getAuth().verifyIdToken(token);
  const db = getFirestore();

  // Entitlement is written by the RevenueCat webhook — never by the client.
  const userSnap = await db.doc(`users/${uid}`).get();
  const isPro = userSnap.get("isPro") === true;

  if (!isPro) {
    const day = new Date().toISOString().slice(0, 10);
    const ref = db.doc(`users/${uid}/meta/usage`);
    const used = await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const stored = snap.exists && snap.get("day") === day ? snap.data()! : { day };
      const next = (stored[feature] ?? 0) + 1;
      tx.set(ref, { ...stored, day, [feature]: next }, { merge: true });
      return next;
    });
    if (used > FREE_LIMITS[feature]) throw { status: 429, message: "daily limit" };
  }
  return uid;
}

// Ask for strict JSON and parse defensively — the client validates again.
async function generate(system: string, user: string) {
  const client = new Anthropic({ apiKey: ANTHROPIC_KEY.value() });
  const msg = await client.messages.create({
    model: "claude-sonnet-5",
    max_tokens: 8000,
    system,
    messages: [{ role: "user", content: user }],
  });
  const text = msg.content
    .filter((b): b is Anthropic.TextBlock => b.type === "text")
    .map((b) => b.text)
    .join("");
  // Strip accidental markdown fences before parsing.
  const cleaned = text.replace(/^```(?:json)?\s*/m, "").replace(/```\s*$/m, "");
  return JSON.parse(cleaned);
}

export const plan = onRequest({ secrets: [ANTHROPIC_KEY], cors: true }, async (req, res) => {
  try {
    await authorise(req, "plan");
    const b = req.body;
    const days = Math.ceil(
      (new Date(b.examDate).getTime() - new Date(b.startDate).getTime()) / 86400000
    );
    const data = await generate(
      `You are an exam study planner. Reply with ONLY a JSON object, no prose:
{"strategy": string, "dailyGoalMinutes": number, "tasks": [
  {"dayOffset": number, "subject": string, "topic": string,
   "startMinutes": number, "durationMinutes": number,
   "kind": "focus"|"revision"|"practice"|"mock"}]}
Rules: dayOffset in [0, ${Math.min(days, 42) - 1}]. startMinutes between 300 and 1380.
durationMinutes between 15 and 120. Use ONLY these subject names: ${b.subjects
        .map((s: any) => s.name)
        .join(", ")}. Do not overlap blocks on the same day. Weight harder
subjects more heavily. Make the final ~20% of days revision, and the last two
days full mock papers.`,
      JSON.stringify(b)
    );
    res.json({ data });
  } catch (e: any) {
    res.status(e.status ?? 500).json({ error: e.message ?? "failed" });
  }
});

// `quiz` and `explain` follow the same shape with their own system prompts.
```

## Setting the endpoint

The app reads the endpoint at build time — an unset value means "on-device
only", which is why the project runs with no backend at all:

```bash
flutter build apk --release \
  --dart-define=AI_ENDPOINT=https://your-region-project.cloudfunctions.net
```

## Why limits are enforced twice

`UsageTracker` on the client exists to keep the UI honest ("2 of 3 left today")
and to avoid pointless network calls. It is **not** a security boundary —
anything client-side can be bypassed. The function above enforces the same
limits per uid in a Firestore transaction, which is the one that actually
protects your model spend.
