"use client";

import { useEffect, useState, type FormEvent } from "react";
import { createClient } from "@/lib/supabase/client";

type ResearchResult = {
  status?: string;
  report?: {
    executive_summary?: string;
    key_findings?: Array<{ finding: string; citations?: string[] }>;
  };
  sources?: Array<{ id: string; title: string; url: string }>;
  quality_note?: string;
};

export default function Home() {
  const [question, setQuestion] = useState("");
  const [language, setLanguage] = useState("mn");
  const [busy, setBusy] = useState(false);
  const [result, setResult] = useState<ResearchResult | null>(null);
  const [error, setError] = useState("");
  const [supabase] = useState(() => createClient());
  const [authMode, setAuthMode] = useState<"signup" | "login">("signup");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [authBusy, setAuthBusy] = useState(false);
  const [authMessage, setAuthMessage] = useState("");
  const [authError, setAuthError] = useState("");
  const [userEmail, setUserEmail] = useState<string | null>(null);

  useEffect(() => {
    supabase.auth.getUser().then(({ data }) => setUserEmail(data.user?.email ?? null));
    const { data: listener } = supabase.auth.onAuthStateChange((_event, session) => {
      setUserEmail(session?.user?.email ?? null);
    });
    return () => listener.subscription.unsubscribe();
  }, [supabase]);

  async function handleAuth(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setAuthBusy(true);
    setAuthMessage("");
    setAuthError("");
    try {
      if (authMode === "signup") {
        const { data, error: signUpError } = await supabase.auth.signUp({
          email,
          password,
          options: { emailRedirectTo: `${window.location.origin}/auth/callback` },
        });
        if (signUpError) throw signUpError;
        if (data.session) {
          setAuthMessage("Бүртгэл амжилттай. Та нэвтэрлээ.");
        } else {
          setAuthMessage("Бүртгэл үүслээ. Имэйлээ нээж баталгаажуулах холбоос дээр дарна уу.");
        }
      } else {
        const { error: signInError } = await supabase.auth.signInWithPassword({ email, password });
        if (signInError) throw signInError;
        setAuthMessage("Амжилттай нэвтэрлээ.");
      }
    } catch (err) {
      setAuthError(err instanceof Error ? err.message : "Нэвтрэхэд алдаа гарлаа.");
    } finally {
      setAuthBusy(false);
    }
  }

  async function handleSignOut() {
    const { error: signOutError } = await supabase.auth.signOut();
    if (signOutError) setAuthError(signOutError.message);
    else {
      setAuthMessage("Та системээс гарлаа.");
      setAuthError("");
    }
  }

  async function run() {
    setBusy(true);
    setError("");
    setResult(null);
    try {
      const base = process.env.NEXT_PUBLIC_API_BASE_URL || "http://localhost:8000";
      const response = await fetch(`${base}/v1/research/run`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ question, language, max_sources: 8 }),
      });
      const data = await response.json();
      if (!response.ok) throw new Error(data.detail || "Research request failed");
      setResult(data);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Unexpected error");
    } finally {
      setBusy(false);
    }
  }

  return (
    <main className="shell">
      <header className="top">
        <div className="brand">✳ Research Agent</div>
        <span className="pill">Mongolian · English</span>
      </header>

      <section className="hero">
        <h1>Судалгаагаа эхлүүлээрэй.</h1>
        <p>Олон эх сурвалжаас мэдээлэл цуглуулж, нотолгоонд суурилсан тайлан гаргана.</p>
      </section>

      <section className="panel auth-panel">
        <div className="auth-heading">
          <div>
            <h2>{userEmail ? "Таны бүртгэл" : authMode === "signup" ? "Шинэ бүртгэл үүсгэх" : "Бүртгэлдээ нэвтрэх"}</h2>
            <p>{userEmail ? userEmail : "Судалгааны ажлаа хадгалах, үргэлжлүүлэхийн тулд бүртгүүлнэ үү."}</p>
          </div>
          {userEmail && <button className="button secondary-button" type="button" onClick={handleSignOut}>Гарах</button>}
        </div>
        {!userEmail && (
          <>
            <div className="auth-tabs">
              <button type="button" className={authMode === "signup" ? "auth-tab active" : "auth-tab"} onClick={() => { setAuthMode("signup"); setAuthMessage(""); setAuthError(""); }}>Бүртгүүлэх</button>
              <button type="button" className={authMode === "login" ? "auth-tab active" : "auth-tab"} onClick={() => { setAuthMode("login"); setAuthMessage(""); setAuthError(""); }}>Нэвтрэх</button>
            </div>
            <form className="auth-form" onSubmit={handleAuth}>
              <label htmlFor="auth-email">Имэйл хаяг</label>
              <input id="auth-email" type="email" autoComplete="email" required value={email} onChange={(event) => setEmail(event.target.value)} placeholder="name@example.com" />
              <label htmlFor="auth-password">Нууц үг</label>
              <input id="auth-password" type="password" autoComplete={authMode === "signup" ? "new-password" : "current-password"} minLength={8} required value={password} onChange={(event) => setPassword(event.target.value)} placeholder="Хамгийн багадаа 8 тэмдэгт" />
              <button className="button" type="submit" disabled={authBusy}>{authBusy ? "Түр хүлээнэ үү…" : authMode === "signup" ? "Бүртгэл үүсгэх →" : "Нэвтрэх →"}</button>
            </form>
          </>
        )}
        {authMessage && <p className="auth-success" role="status">{authMessage}</p>}
        {authError && <p className="error" role="alert">{authError}</p>}
      </section>

      <section className="panel research">
        <textarea value={question} onChange={(event) => setQuestion(event.target.value)} placeholder="Судлах асуултаа дэлгэрэнгүй бичнэ үү…" />
        <div className="actions">
          <select value={language} onChange={(event) => setLanguage(event.target.value)} aria-label="Report language">
            <option value="mn">Монгол хэл</option>
            <option value="en">English</option>
          </select>
          <button className="button" disabled={busy || question.trim().length < 12} onClick={run}>{busy ? "Судалж байна…" : "Судалгаа эхлүүлэх →"}</button>
        </div>
        {error && <p className="error">{error}</p>}
      </section>

      <section className="grid">
        <div className="panel stat"><span>Research engine</span><strong>AI + Web</strong><span>OpenAI · Tavily</span></div>
        <div className="panel stat"><span>Evidence</span><strong>Citations</strong><span>Source-linked findings</span></div>
        <div className="panel stat"><span>Languages</span><strong>2</strong><span>Монгол · English</span></div>
      </section>

      {result && (
        <section className="panel result">
          <h2>Судалгааны тайлан</h2>
          <p><b>Төлөв:</b> {result.status}</p>
          <h3>Executive summary</h3>
          <p>{result.report?.executive_summary}</p>
          <h3>Гол олдворууд</h3>
          {result.report?.key_findings?.map((finding, index) => <p key={index}>{finding.finding} <small>[{(finding.citations || []).join(", ")}]</small></p>)}
          <h3>Эх сурвалж</h3>
          {result.sources?.map((source) => <p key={source.id}><a href={source.url} target="_blank" rel="noreferrer">{source.id} · {source.title}</a></p>)}
          <p className="muted">{result.quality_note}</p>
        </section>
      )}
    </main>
  );
}
