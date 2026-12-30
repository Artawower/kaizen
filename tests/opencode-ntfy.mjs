import plugin from "../dotfiles/dot_config/opencode/plugins/ntfy.js"

process.env.OPENCODE_NTFY_TOPIC = "test"
process.env.OPENCODE_NTFY_SERVER = "https://ntfy.invalid"
process.env.OPENCODE_NTFY_SETTLE_MS = "0"
process.env.OPENCODE_NTFY_REQUIRE_QUIET_PTY = "false"

const messages = []
globalThis.fetch = async (_, { body }) => {
  messages.push(body)
  return { ok: true }
}

const location = { directory: "/project" }
const events = [
  ["session.text.ended", { text: "Private question?" }],
  ["session.execution.succeeded"],
  ["session.execution.failed", { sessionID: "child" }],
  ["session.execution.failed", { sessionID: "failed" }],
  ["session.execution.succeeded", { sessionID: "done" }],
  ["form.created", { form: { id: "f", sessionID: "root" } }],
  ["form.cancelled", { id: "f" }],
  ["permission.asked", { id: "p" }],
  ["permission.asked", { id: "p" }],
]

const stop = plugin.setup({
  location,
  session: { get: async ({ sessionID }) => ({ location, parentID: sessionID === "child" ? "root" : undefined }) },
  event: {
    subscribe: ({ types }) => events
      .filter(([type]) => types.includes(type))
      .map(([type, data]) => ({ type, location, data: { sessionID: "root", ...data } })),
  },
})

await new Promise(resolve => setTimeout(resolve, 0))
await new Promise(resolve => setTimeout(resolve, 0))
stop()
if (messages.sort().join("|") !== "Permission requested.|Task failed.|Waiting for your input.") {
  throw new Error(`Unexpected notifications: ${JSON.stringify(messages)}`)
}
