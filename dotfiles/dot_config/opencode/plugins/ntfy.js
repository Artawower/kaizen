const types = [
  "session.execution.started", "session.execution.interrupted",
  "session.execution.succeeded", "session.execution.failed", "session.text.ended",
  "permission.asked", "permission.replied", "form.created", "form.replied", "form.cancelled",
]

const question = /\?\s*$|\b(please (provide|share|confirm)|let me know|waiting for your|before i continue|which option|would you like|should i)\b/i

export default {
  id: "kaizen.ntfy",
  setup(ctx) {
    const env = process.env
    const topic = env.OPENCODE_NTFY_TOPIC?.trim()
    if (!topic) {
      console.warn("[ntfy] OPENCODE_NTFY_TOPIC is unset; notifications disabled")
      return
    }
    const server = (env.OPENCODE_NTFY_SERVER || "https://ntfy.sh").replace(/\/+$/, "")
    const headers = {
      Title: "OpenCode",
      Priority: env.OPENCODE_NTFY_PRIORITY || "high",
      Tags: env.OPENCODE_NTFY_TAGS || "computer",
    }
    if (env.OPENCODE_NTFY_TOKEN) headers.Authorization = `Bearer ${env.OPENCODE_NTFY_TOKEN}`
    if (env.OPENCODE_NTFY_CLICK) headers.Click = env.OPENCODE_NTFY_CLICK

    const controller = new AbortController()
    const { signal } = controller
    const questions = new Set()
    const pending = new Map()
    const delay = Number(env.OPENCODE_NTFY_SETTLE_MS || 4000)

    function cancel(key) {
      clearTimeout(pending.get(key))
      pending.delete(key)
    }

    function schedule(key, sessionID, body) {
      cancel(key)
      const timer = setTimeout(async () => {
        try {
          const session = await ctx.session.get({ sessionID })
          if (session.parentID || session.location.directory !== ctx.location.directory) return
          if (env.OPENCODE_NTFY_REQUIRE_QUIET_PTY === "true") {
            const terminals = await ctx.pty.list()
            if (terminals.some(pty => pty.status === "running" && pty.cwd === session.location.directory)) return
          }
          if (pending.get(key) !== timer || signal.aborted) return
          const response = await fetch(`${server}/${encodeURIComponent(topic)}`, {
            method: "POST", headers, body, redirect: "error",
            signal: AbortSignal.any([signal, AbortSignal.timeout(10000)]),
          })
          if (!response.ok) console.warn("[ntfy] HTTP", response.status)
          else if (env.OPENCODE_NTFY_DEBUG === "true") console.info("[ntfy] sent")
        } catch {
          if (!signal.aborted) console.warn("[ntfy] notification failed")
        } finally {
          if (pending.get(key) === timer) pending.delete(key)
        }
      }, Number.isFinite(delay) && delay >= 0 ? delay : 4000)
      pending.set(key, timer)
    }

    async function listen() {
      for await (const { type, data, location } of ctx.event.subscribe({ types, signal })) {
        if (signal.aborted) break
        if (location && location.directory !== ctx.location.directory) continue
        const { sessionID, id } = data.form ?? data
        if (!sessionID || sessionID === "global") continue
        switch (type) {
          case "permission.asked":
            schedule(id, sessionID, "Permission requested.")
            break
          case "form.created":
            schedule(id, sessionID, "Waiting for your input.")
            break
          case "permission.replied":
          case "form.replied":
          case "form.cancelled":
            cancel(data.requestID ?? id)
            break
          case "session.text.ended":
            if (question.test(data.text)) questions.add(sessionID)
            else questions.delete(sessionID)
            break
          default:
            cancel(sessionID)
            if (type === "session.execution.failed") {
              schedule(sessionID, sessionID, "Task failed.")
            } else if (type === "session.execution.succeeded" && questions.has(sessionID)) {
              schedule(sessionID, sessionID, "Waiting for your input.")
            }
            questions.delete(sessionID)
        }
      }
    }

    listen().catch(() => {
      if (!signal.aborted) console.warn("[ntfy] event stream stopped")
    })
    return () => {
      controller.abort()
      for (const timer of pending.values()) clearTimeout(timer)
      pending.clear()
    }
  },
}
