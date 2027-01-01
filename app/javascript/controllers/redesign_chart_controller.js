import { Controller } from "@hotwired/stimulus";

// Shows the value under the pointer on a Redesign::LineChart.
export default class extends Controller {
  static targets = ["cursor", "tip"];
  static values = { points: Array };

  show(event) {
    const box = this.element.getBoundingClientRect();
    const last = this.pointsValue.length - 1;
    const ratio = (event.clientX - box.left) / box.width;
    const index = Math.max(0, Math.min(last, Math.round(ratio * last)));
    const left = (index / last) * 100;

    this.tipTarget.textContent = this.pointsValue[index][1];
    this.cursorTarget.hidden = false;
    this.tipTarget.hidden = false;
    this.cursorTarget.style.left = `${left}%`;

    // Keep the whole label inside the chart at either end.
    const half = this.tipTarget.offsetWidth / 2;
    const center = (left / 100) * box.width;
    this.tipTarget.style.left = `${Math.max(half, Math.min(box.width - half, center))}px`;
  }

  hide() {
    this.cursorTarget.hidden = true;
    this.tipTarget.hidden = true;
  }
}
