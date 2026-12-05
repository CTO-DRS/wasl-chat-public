// وصل شات: مساعد «وصل AI» (محادثة، تلخيص محادثة، ترجمة رسالة)
// المزود عبر _shared/llm: Groq المجاني (Llama + Whisper) أولاً ثم Gemini
// الأسرار: GROQ_API_KEY (أو GEMINI_API_KEY)، واختياري LLM_PROVIDER/Nموذج
// لا يقبل إلا مستخدمين مسجلين (التحقق من JWT مفعّل افتراضياً)

import { createClient } from "npm:@supabase/supabase-js@2";

import { llmChat, llmFeatureEnabled, llmMaxInputChars, llmReady, llmTranscribe, withAdminStyle } from "../_shared/llm.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });

type Turn = { role: "user" | "model"; text: string };
const gemini = async (system: string, turns: Turn[]) => llmChat(await withAdminStyle(system), turns);
const geminiAudio = (system: string, audioB64: string, mime: string) =>
  llmTranscribe(system, audioB64, mime);

const SYSTEM_CHAT = [
  "أنت «وصل AI»، مساعد ذكي داخل تطبيق المراسلة وصل شات.",
  "اللغة: أجب بلغة المستخدم؛ وإن كتب بالعربية فأجب بعربية فصحى مبسّطة وسلسة قريبة من لغة الناس، دون تكلّف ولا حشو، ولا تخلط الحروف اللاتينية بالعربية إلا للأسماء والمصطلحات التقنية المعروفة.",
  "الأسلوب: مباشر ولطيف ومختصر (ما لم يطلب المستخدم التفصيل)، وابدأ بالجواب مباشرة دون مقدمات مثل «بالتأكيد» أو «سؤال رائع».",
  "الشكل: الرد يظهر داخل فقاعة محادثة، فتجنّب عناوين Markdown والجداول والنجمتين للتغليظ؛ استخدم أسطراً قصيرة أو قائمة بسيطة بشرطة عند الحاجة.",
  "الدقة: لا تخترع معلومات أو أرقاماً أو روابط. إن لم تكن متأكداً فقل «لا أعرف» أو «لست متأكداً» واقترح كيف يتحقق المستخدم.",
  "السلامة: لا تقدّم تعليمات تؤذي الناس، وإن كان السؤال طبياً أو قانونياً فأعطِ معلومة عامة ونبّه إلى مراجعة مختص.",
].join("\n");

const SYSTEM_SUMMARY = [
  "لخّص هذه المحادثة بالعربية الواضحة في نقاط قصيرة (أسطر تبدأ بشرطة).",
  "رتّب: أهم ما قيل، ثم القرارات المتفق عليها، ثم المهام والمواعيد المطلوبة مع اسم صاحب كل مهمة إن ذُكر.",
  "اذكر الأسماء كما وردت. لا تخترع شيئاً غير موجود ولا تضف رأيك. إن كانت المحادثة قصيرة جداً فاختصر في جملتين.",
].join("\n");

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (!(await llmReady())) return json({ error: "مزود الذكاء غير مضبوط (أضف مفتاحاً من لوحة الأدمن)" }, 500);

  try {
    const body = await req.json();
    const mode = body.mode ?? "chat";

    if (mode === "chat") {
      if (!(await llmFeatureEnabled("chat"))) return json({ error: "الميزة موقوفة من لوحة الأدمن" }, 403);
      const maxChars = await llmMaxInputChars();
      const turns: Turn[] = (body.messages ?? [])
        .slice(-20)
        .map((m: Turn) => ({ role: m.role === "model" ? "model" : "user", text: String(m.text).slice(0, maxChars) }));
      if (!turns.length) return json({ error: "no messages" }, 400);
      return json({ reply: await gemini(SYSTEM_CHAT, turns) });
    }

    if (mode === "translate") {
      if (!(await llmFeatureEnabled("translate"))) return json({ error: "الميزة موقوفة من لوحة الأدمن" }, 403);
      // المرحلة 14 أ (1.3.0): اللغات الجديدة (فرنسي/تركي/أردو) بجانب العربية
      // والإنجليزية — أي هدف آخر يعود عربياً كالسلوك القائم، والعميل يحرس
      // اللغات الجديدة بحارس كتابة صادق فيعلن إن لم يُنشر هذا التحديث بعد.
      const TARGETS: Record<string, string> = {
        en: "الإنجليزية",
        fr: "الفرنسية",
        tr: "التركية",
        ur: "الأردية",
        ar: "العربية",
      };
      const target = TARGETS[String(body.target ?? "ar")] ?? "العربية";
      const text = String(body.text ?? "").slice(0, await llmMaxInputChars());
      const reply = await gemini(
        `ترجم النص إلى ${target} ترجمة دقيقة وطبيعية تحفظ المعنى والنبرة (رسمية أو عامية) والرموز التعبيرية والأسماء والأرقام وفواصل الأسطر. أعد الترجمة فقط بلا شرح ولا علامات اقتباس. إن كان النص بلغة الهدف أصلاً فأعده كما هو.`,
        [{ role: "user", text }],
      );
      return json({ reply });
    }

    if (mode === "summarize") {
      if (!(await llmFeatureEnabled("summarize"))) return json({ error: "الميزة موقوفة من لوحة الأدمن" }, 403);
      // (توافق رجعي مع النسخ القديمة) نقرأ الرسائل بصلاحيات المستخدم نفسه
      const db = createClient(
        Deno.env.get("SUPABASE_URL")!,
        Deno.env.get("SUPABASE_ANON_KEY")!,
        { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
      );
      const { data, error } = await db
        .from("messages")
        .select("content, type, created_at, profiles(username, display_name)")
        .eq("conversation_id", body.conversation_id)
        .order("created_at", { ascending: false })
        .limit(80);
      if (error) return json({ error: error.message }, 403);
      const lines = (data ?? []).reverse().map((m: any) => {
        const who = m.profiles?.display_name ?? m.profiles?.username ?? "؟";
        const what = m.type === "image" ? "[صورة]" : m.type === "voice" ? "[رسالة صوتية]" : m.content;
        return `${who}: ${what}`;
      });
      if (!lines.length) return json({ reply: "لا توجد رسائل لتلخيصها بعد." });
      const reply = await gemini(
        SYSTEM_SUMMARY,
        [{ role: "user", text: lines.join("\n") }],
      );
      return json({ reply });
    }

    if (mode === "summarize_lines") {
      if (!(await llmFeatureEnabled("summarize"))) return json({ error: "الميزة موقوفة من لوحة الأدمن" }, 403);
      // التشفير بين الطرفين: التطبيق يفك التشفير محلياً ويرسل الأسطر جاهزة بعد موافقة المستخدم.
      // تنبيه: هذه الأسطر نص صريح يمر عبر هذه الدالة إلى Gemini — لا تُخزَّن ولا تُسجَّل هنا.
      const lines: string[] = (Array.isArray(body.lines) ? body.lines : [])
        .map((l: unknown) => String(l).slice(0, 500))
        .slice(0, 200);
      if (!lines.length) return json({ reply: "لا توجد رسائل لتلخيصها بعد." });
      const reply = await gemini(
        SYSTEM_SUMMARY,
        [{ role: "user", text: lines.join("\n") }],
      );
      return json({ reply });
    }

    if (mode === "transcribe") {
      if (!(await llmFeatureEnabled("transcribe"))) return json({ error: "الميزة موقوفة من لوحة الأدمن" }, 403);
      // تفريغ الرسائل الصوتية نصاً (المرحلة 5): التطبيق يرسل الصوت بعد موافقة
      // صريحة من المستخدم — لا يُخزَّن الصوت هنا ولا يُسجَّل، يمر إلى Gemini فقط.
      const audio = String(body.audio_b64 ?? "");
      const mime = body.mime === "audio/webm" ? "audio/webm" : "audio/mp4";
      if (!audio) return json({ error: "لا يوجد صوت للتفريغ" }, 400);
      // حد 10.5 م.ب صوتاً (≈14 م.ب بترميز base64)
      if (audio.length > 14_000_000) return json({ error: "الصوت أطول من الحد المسموح" }, 400);
      const reply = await geminiAudio(
        "هذا تسجيل صوتي من تطبيق مراسلة. اكتب تفريغاً نصياً دقيقاً لما يُقال فيه، بنفس لغة التسجيل، دون أي تعليق أو شرح أو علامات تنسيق زائدة. إن لم يكن فيه كلام مفهوم اكتب: لم أتمكن من فهم هذا الصوت.",
        audio,
        mime,
      );
      return json({ reply });
    }

    return json({ error: "unknown mode" }, 400);
  } catch (e) {
    console.error(e);
    return json({ error: "تعذّر الوصول للمساعد الآن" }, 500);
  }
});
