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
    return labels.length ? labels.join("; ") : this.placeholder;
  }

  get normalizedTerm() {
    return this.searchTerm.trim().toLowerCase();
  }

  get visibleValues() {
    return this._rows
      .filter((row) => row.label.toLowerCase().includes(this.normalizedTerm))
      .map((row) => row.value);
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

  /** Selects the rows that match the search; all rows when the search is empty. */
  handleSelectAll() {
    this.selection = [...new Set([...this.selection, ...this.visibleValues])];
    this.notifyChange();
  }

  /** Deselects the rows that match the search; all rows when the search is empty. */
  handleDeselectAll() {
    const visible = this.visibleValues;
    this.selection = this.selection.filter(
      (selected) => !visible.includes(selected)
    );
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
