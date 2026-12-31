import { Controller } from "@hotwired/stimulus";

// Chips for the usual categories in front of a DS::CategorySelect. The select
// keeps the value; "More" opens its menu and shows what was picked there.
export default class extends Controller {
  static targets = ["chip", "more"];

  connect() {
    this.#trigger.tabIndex = -1;
    this.#trigger.addEventListener("focus", this.#focusMore);
    this.sync();
  }

  disconnect() {
    this.#trigger?.removeEventListener("focus", this.#focusMore);
  }

  // Pressing the current category again clears it.
  pick({ currentTarget }) {
    const id =
      currentTarget.getAttribute("aria-pressed") === "true"
        ? ""
        : currentTarget.dataset.categoryId;
    this.#options.find((option) => option.dataset.categoryId === id)?.click();
  }

  // The select closes on clicks outside itself, and this button is outside.
  open(event) {
    event.stopPropagation();
    this.#trigger.click();
  }

  sync() {
    const id = this.element.querySelector(
      '[data-category-select-target="hiddenInput"]',
    ).value;
    for (const chip of this.chipTargets)
      chip.setAttribute("aria-pressed", chip.dataset.categoryId === id);

    const other =
      id && !this.chipTargets.some((chip) => chip.dataset.categoryId === id);
    const name =
      other &&
      this.#options.find((option) => option.dataset.categoryId === id)?.dataset
        .categoryName;
    this.moreTarget.textContent = name || this.moreTarget.dataset.label;
    this.moreTarget.setAttribute("aria-pressed", Boolean(name));
  }

  #focusMore = () => this.moreTarget.focus();

  get #trigger() {
    return this.element.querySelector('[data-category-select-target="button"]');
  }

  get #options() {
    return [
      ...this.element.querySelectorAll(
        '[data-category-select-target="option"]',
      ),
    ];
  }
}
