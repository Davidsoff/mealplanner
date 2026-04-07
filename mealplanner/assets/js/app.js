import * as DOM from "alpinejs";

window.Alpine = DOM;
DOM.start();

import "phoenix_html";
import { Socket } from "phoenix";
import { LiveSocket } from "phoenix_live_view";

let csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content");
let liveSocket = new LiveSocket("/live", Socket, {
  params: { _csrf_token: csrfToken },
  hooks: {},
  dom: {
    onBeforeElmUpdated(from, to) {
      if (!from.isEqualNode(to)) {
        document.body.classList.add("page-transitioning");
      }
    },
  },
});

liveSocket.connect();

window.addEventListener("phoenix:page-loading-stop", () => {
  document.body.classList.remove("page-transitioning");
});

window.liveSocket = liveSocket;
