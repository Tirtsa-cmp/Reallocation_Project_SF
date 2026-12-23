import { LightningElement, api } from "lwc";

const COLUMNS = [
  { label: "Client Name", fieldName: "name", type: "text" },
  { label: "Id", fieldName: "id", type: "text" },
  { label: "Segment", fieldName: "segment", type: "text" },
  { label: "Main Store", fieldName: "mainStoreName", type: "text" },
  { label: "Current SA", fieldName: "mainSaName", type: "text" }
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
