import { Controller } from "@hotwired/stimulus";

// Manages the list of recurring transaction boxes (add / remove).
export default class extends Controller {
  static targets = ["list", "template", "box"];

  add() {
    const fragment = this.templateTarget.content.cloneNode(true);
    this.listTarget.appendChild(fragment);
    const boxes = this.boxTargets;
    boxes[boxes.length - 1].querySelector("input, select")?.focus();
  }

  remove(event) {
    event.currentTarget.closest("[data-recurring-templates-target='box']")?.remove();
  }
}
