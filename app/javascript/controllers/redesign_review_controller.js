import { Controller } from "@hotwired/stimulus";

const PROGRESS = "redesign-review-total";
const LAST = "redesign-review-last";

// Every answer loads the next step from the server, which only knows what is
// left. How many there were at the start, and what Undo would take back, are
// kept for this tab until the person leaves the review.
export default class extends Controller {
  static targets = ["bar", "position", "picker", "toast", "toastText"];
  static values = {
    remaining: Number,
    position: Number,
    positionText: String,
    savedText: String,
  };

  connect() {
    this.show();
  }

  // Also runs after a morph, which is how Turbo shows the next step when only
  // the query string changed.
  show() {
    if (document.documentElement.hasAttribute("data-turbo-preview")) return;

    this.#showProgress();
    this.#showToast();
  }

  disconnect() {
    clearTimeout(this.toastTimer);
    if (window.location.pathname !== this.#path)
      sessionStorage.removeItem(PROGRESS);
  }

  openPicker() {
    this.pickerTarget.querySelector("dialog").showModal();
    this.pickerTarget.querySelector("input[type=search]").focus();
  }

  remember({ currentTarget, detail: { success, formSubmission } }) {
    if (!success) return;

    const entries = [
      ...currentTarget.querySelectorAll('input[name="entry_ids[]"]'),
    ].map((input) => ({
      url: input.dataset.undoUrl,
      id: input.dataset.transactionId,
    }));
    const last = {
      category: formSubmission.submitter?.dataset.name,
      entries,
      back: window.location.href,
    };
    sessionStorage.setItem(LAST, JSON.stringify(last));
  }

  async undo() {
    const { entries, back } = this.last;
    this.toastTarget.hidden = true;
    const token = document.querySelector('meta[name="csrf-token"]')?.content;
    for (const { url, id } of entries) {
      const body = new FormData();
      body.set("entry[entryable_type]", "Transaction");
      body.set("entry[entryable_attributes][id]", id);
      body.set("entry[entryable_attributes][category_id]", "");
      await fetch(url, {
        method: "PATCH",
        headers: {
          "X-CSRF-Token": token,
          Accept: "text/vnd.turbo-stream.html",
        },
        body,
      });
    }
    Turbo.visit(back, { action: "replace" });
  }

  #showProgress() {
    if (!this.hasPositionTarget) return;

    const seen = Number(sessionStorage.getItem(PROGRESS)) || 0;
    const total = Math.max(seen, this.remainingValue);
    sessionStorage.setItem(PROGRESS, total);

    const before = total - this.remainingValue + this.positionValue;
    this.barTarget.style.width = `${(before / total) * 100}%`;
    this.positionTarget.textContent = this.positionTextValue
      .replace("{current}", Math.min(before + 1, total))
      .replace("{total}", total);
  }

  #showToast() {
    clearTimeout(this.toastTimer);
    this.toastTarget.hidden = true;
    this.last = JSON.parse(sessionStorage.getItem(LAST) || "null");
    sessionStorage.removeItem(LAST);
    if (!this.last?.category) return;

    this.toastTextTarget.textContent = this.savedTextValue.replace(
      "{category}",
      this.last.category,
    );
    this.toastTarget.hidden = false;
    this.toastTimer = setTimeout(() => {
      this.toastTarget.hidden = true;
    }, 8000);
  }

  #path = window.location.pathname;
}
