import { LightningElement, api } from "lwc";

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

  handleLoadMore() {
    if (!this.hasMore || this.isLoading) {
      return;
    }
    this.dispatchEvent(new CustomEvent("loadmore"));
  }
  get hasClient() {
    return Array.isArray(this.clients) && this.clients.length > 0;
  }
}
