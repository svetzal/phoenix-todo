import "phoenix_html"
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import {hooks as colocatedHooks} from "phoenix-colocated/todo"
import ArmatureDialog from "../../deps/armature/priv/static/armature-dialog.js"
import ArmatureToasts from "../../deps/armature/priv/static/armature-toasts.js"

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: {...colocatedHooks, ArmatureDialog, ArmatureToasts},
})

liveSocket.connect()

// For the browser console: liveSocket.enableDebug(), liveSocket.enableLatencySim(1000)
window.liveSocket = liveSocket
