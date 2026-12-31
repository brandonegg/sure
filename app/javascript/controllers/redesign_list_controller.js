import { Controller } from "@hotwired/stimulus";

// A page of transactions, optionally with a detail panel beside the list. Rows
// open in the panel where it is visible and in a dialog where it isn't.
//
// Edits answer with Turbo Streams that target the classic markup, so this
// refreshes the page (a morph) after one. While a dialog is open only the
// dialog reloads, because a morph would close it.
export default class extends Controller {
  static targets = ["panel"];

  panelTargetConnected(panel) {
    if (!this.#panelFits) return this.highlight();

    const frame = panel.querySelector("turbo-frame");
    if (!frame.src) frame.src = frame.dataset.first;
  }

  open(event) {
    const row = event.currentTarget;
    const inPanel = this.#panelFits;
    row.dataset.turboFrame = inPanel ? "redesign_panel" : "drawer";
    if (!inPanel) return;

    this.closed = false;
    this.#mark(row);
  }

  close() {
    this.closed = true;
    this.#mark(null);
  }

  refresh({ detail: { success, fetchResponse } }) {
    if (!success || !fetchResponse?.contentType?.includes("turbo-stream"))
      return;

    if (document.querySelector("dialog[open]")) {
      this.stale = true;
      const drawer = document.getElementById("drawer");
      if (drawer?.src) drawer.reload();
    } else {
      this.#reload();
    }
  }

  dialogClosed() {
    // Reloading the drawer replaces its dialog, so look again once that settled.
    if (this.stale)
      requestAnimationFrame(() => {
        if (this.stale && !document.querySelector("dialog[open]"))
          this.#reload();
      });
  }

  // The server marks the first row, but the panel may be showing another one.
  highlight() {
    if (!this.hasPanelTarget) return;
    if (this.closed || !this.#panelFits) return this.#mark(null);

    const src = document.getElementById("redesign_panel")?.src;
    if (!src) return;

    const path = new URL(src, window.location.href).pathname;
    this.#mark(this.#rows.find((link) => link.pathname === path) || null);
  }

  #reload() {
    this.stale = false;
    Turbo.visit(window.location.href, { action: "replace" });
  }

  #mark(row) {
    for (const link of this.#rows) {
      link.classList.toggle("su-row--on", link === row);
      if (link === row) link.setAttribute("aria-current", "true");
      else link.removeAttribute("aria-current");
    }
    this.panelTarget.classList.toggle("lg:block", !this.closed);
  }

  get #rows() {
    return [...this.element.querySelectorAll("a[data-redesign-row]")];
  }

  get #panelFits() {
    return (
      this.hasPanelTarget && window.matchMedia("(min-width: 1024px)").matches
    );
  }
}
