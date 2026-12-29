import { LightningElement, wire, api } from "lwc";
import getSegmentOptions from "@salesforce/apex/ReallocationController.getSegmentOptions";

const COLUMNS = [
  { label: "Client Name", fieldName: "name", type: "text" },
  { label: "Id", fieldName: "id", type: "text" },
  { label: "Segment", fieldName: "segment", type: "text" },
  { label: "Main Store", fieldName: "mainStoreName", type: "text" },
  { label: "Current SA", fieldName: "mainSaName", type: "text" },
  {
    label: "Last 12 Months Spend",
    fieldName: "last12MonthsSpend",
    type: "currency",
    typeAttributes: { currencyCode: "EUR" } // adapte selon la devise de ton org
  },
  {
    label: "Lifetime Spend",
    fieldName: "lifetimeSpend",
    type: "currency",
    typeAttributes: { currencyCode: "EUR" }
  },
  { label: "Nationality", fieldName: "nationality", type: "text" }
];

export default class SrResult extends LightningElement {
  @api clients = [];
  @api columns = COLUMNS;
  @api hasMore = false;
  @api isLoading = false;
  @api hasSearched = false;
  @api isSearching = false;
  @api selectedSegments = [];
  @api clientCountryOptions = [];
  @api selectedClientCountries = [];
  @api clientStoreOptions = [];
  @api selectedMainBoutiqueIds = [];
  @api searchTerm = "";
  @api excludeRecentReallocations = false;

  segmentOptions = [];
  searchDebounceTimer;

  @wire(getSegmentOptions)
  wiredSegmentOptions({ data, error }) {
    if (data) {
      this.segmentOptions = data;
    } else if (error) {
      this.segmentOptions = [];
      console.error("getSegmentOptions error", error);
    }
  }

  handleLoadMore() {
    if (!this.hasMore || this.isLoading) {
      return;
    }
    this.dispatchEvent(new CustomEvent("loadmore"));
  }

  get emptyStateMessage() {
    return this.hasSearched
      ? "No client matches the filters"
      : "Choose Sales Associates, then click Search";
  }

  handleSegmentChange(event) {
    this.dispatchEvent(
      new CustomEvent("filterchange", {
        detail: { segments: event.detail.values ?? [] }
      })
    );
  }

  handleCountryChange(event) {
    this.dispatchEvent(
      new CustomEvent("filterchange", {
        detail: { clientCountries: event.detail.values ?? [] }
      })
    );
  }

  handleMainBoutiqueChange(event) {
    this.dispatchEvent(
      new CustomEvent("filterchange", {
        detail: { mainBoutiqueIds: event.detail.values ?? [] }
      })
    );
  }

  handleExcludeRecentChange(event) {
    this.dispatchEvent(
      new CustomEvent("filterchange", {
        detail: { excludeRecentReallocations: event.target.checked }
      })
    );
  }

  get hasClient() {
    return Array.isArray(this.clients) && this.clients.length > 0;
  }

  handleSearchTermChange(event) {
    const value = event.target.value ?? "";
    this.dispatchEvent(
      new CustomEvent("filterchange", {
        detail: { searchTerm: value }
      })
    );
  }
}
