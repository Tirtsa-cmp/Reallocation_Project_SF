import { LightningElement, api } from "lwc";

/**
 * Dropdown with a search bar, checkboxes, "Select All" and "Deselect All".
 * The selected values are sent to the parent in a "change" event.
 */
export default class Multiselect extends LightningElement {
  /** Identifies this instance in the "change" event. */
  @api componentId;
  @api label;
  @api placeholder = "";
  /** Greys the component out, for example until the parent list is chosen. */
  @api disabled = false;

  isOpen = false;
  searchTerm = "";
  selection = [];
  _rows = [];
  _clickedInside = false;
  _documentClickHandler;

  /** Options as an array of { label, value }. Setting new rows clears the selection. */
  @api
  get rows() {
    return this._rows;
  }
  set rows(value) {
    this._rows = Array.isArray(value) ? value : [];
    this.selection = [];
  }
  @api variant;

  get showLabel() {
    return this.variant !== "label-hidden";
  }
  connectedCallback() {
    // A click inside the component is flagged first, so the document listener can tell it apart
    this._documentClickHandler = () => {
      if (this._clickedInside) {
        this._clickedInside = false;
        return;
      }
      this.close();
    };
    document.addEventListener("click", this._documentClickHandler);
  }

  disconnectedCallback() {
    document.removeEventListener("click", this._documentClickHandler);
  }

  renderedCallback() {
    if (!this.isOpen) {
      return;
    }
    // The search only shows or hides rows with CSS: the list itself is never rebuilt
    const term = this.normalizedTerm;
    this.template.querySelectorAll('[data-role="item"]').forEach((item) => {
      item.classList.toggle(
        "slds-hide",
        !item.dataset.label.toLowerCase().includes(term)
      );
    });
    this.template
      .querySelectorAll("lightning-input[data-value]")
      .forEach((checkbox) => {
        checkbox.checked = this.selection.includes(checkbox.dataset.value);
      });
  }

  get triggerClass() {
    return `slds-dropdown-trigger slds-dropdown-trigger_click slds-size_1-of-1${this.isOpen ? " slds-is-open" : ""}`;
  }

  get summary() {
    const labels = this._rows
      .filter((row) => this.selection.includes(row.value))
      .map((row) => row.label);
    return labels.length > 0 ? labels.join("; ") : this.placeholder;
  }

  get normalizedTerm() {
    return this.searchTerm.trim().toLowerCase();
  }

  handleInsideClick() {
    this._clickedInside = true;
  }

  handleKeydown(event) {
    if (event.key === "Escape") {
      this.close();
    }
  }

  handleToggle() {
    if (this.isOpen) {
      this.close();
    } else {
      this.isOpen = true;
    }
  }

  handleSearch(event) {
    event.stopPropagation();
    this.searchTerm = event.target.value || "";
  }

  handleToggleRow(event) {
    event.stopPropagation();
    const { value } = event.target.dataset;
    this.selection = event.target.checked
      ? [...this.selection, value]
      : this.selection.filter((selected) => selected !== value);
    this.notifyChange();
  }

  /** Selects all the rows. */
  handleSelectAll() {
    this.selection = this._rows.map((row) => row.value);
    this.notifyChange();
  }

  /** Deselects all the rows. */
  handleDeselectAll() {
    this.selection = [];

    this.notifyChange();
  }

  close() {
    this.isOpen = false;
    this.searchTerm = "";
  }

  notifyChange() {
    this.dispatchEvent(
      new CustomEvent("change", {
        detail: { componentId: this.componentId, values: [...this.selection] }
      })
    );
  }
}
