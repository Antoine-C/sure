import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="budget-period"
// Picking a start date pre-fills the end date one month later; it stays editable.
export default class extends Controller {
  static targets = ["start", "end"];

  fillEnd() {
    if (!this.startTarget.value) return;

    const [year, month, day] = this.startTarget.value.split("-").map(Number);
    // Clamp to the next month's length (Jan 31 -> Feb 28), then step back a day
    const lastDay = new Date(Date.UTC(year, month + 1, 0)).getUTCDate();
    const end = new Date(Date.UTC(year, month, Math.min(day, lastDay) - 1));

    this.endTarget.min = this.startTarget.value;
    this.endTarget.value = end.toISOString().slice(0, 10);
  }
}
