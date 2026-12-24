import { LightningElement, wire } from "lwc";

// 1. Les imports : un par méthode Apex utilisée
import getStoreOptions from "@salesforce/apex/ReallocationController.getStoreOptions";
import getSalesAssociateOptions from "@salesforce/apex/ReallocationController.getSalesAssociateOptions";
import getCountryOptions from "@salesforce/apex/ReallocationController.getCountryOptions";
import getClients from "@salesforce/apex/ReallocationController.getClients";

/** Container of the single client reallocation screen. */
export default class SingleReallocation extends LightningElement {
  selectedCountries = [];
  selectedStores = [];
  selectedSas = [];
  clients = [];
  hasMore = false;
  isLoaded = false;
  lastId = null;

  // 3. Un @wire par liste
  @wire(getCountryOptions)
  countryOptions;

  @wire(getStoreOptions, { countryCodes: "$selectedCountries" })
  storeOptions;

  @wire(getSalesAssociateOptions, { storeIds: "$selectedStores" })
  saOptions;

  // 4. Des getters qui répondent par vrai ou faux
  get isStoreDisabled() {
    return this.selectedCountries.length === 0;
  }

  get isSaDisabled() {
    return this.selectedStores.length === 0;
  }

  get isSearchDisabled() {
    return this.selectedSas.length === 0;
  }

  get selectedCountriesText() {
    return this.selectedCountries.join(", ");
  }

  // 5. Un gestionnaire par filtre
  handleCountryChange(event) {
    this.selectedCountries = event.detail.values ?? [];
    this.selectedStores = [];
    this.selectedSas = [];
    this.clients = [];
  }

  handleStoreChange(event) {
    this.selectedStores = event.detail.values ?? [];
    this.selectedSas = [];
    this.clients = [];
  }

  handleSaChange(event) {
    this.selectedSas = event.detail.values ?? [];
  }
  get hasMoreLabel() {
    return this.hasMore
      ? "More clients available (pagination pending)"
      : "All clients loaded";
  }

  resetPaginationState() {
    this.clients = [];
    this.hasMore = false;
    this.lastId = null;
  }
  async handleSearch() {
    if (!this.selectedSas?.length) {
      this.resetPaginationState();
      return;
    }

    this.clients = [];
    this.hasMore = false;
    this.lastId = null;
    this.isLoading = true;

    try {
      const page = await getClients({
        saIds: this.selectedSas,
        lastId: null
      });
      this.clients = Array.isArray(page?.rows) ? page.rows : [];
      this.hasMore = Boolean(page?.hasMore);
      this.lastId =
        this.clients.length > 0
          ? this.clients[this.clients.length - 1].id
          : null;
    } catch (error) {
      this.clients = [];
      this.hasMore = false;
      this.lastId = null;
      console.error(
        "getClients failed:",
        error?.body?.message ?? error?.message
      );
    } finally {
      this.isLoading = false;
    }
  }

  async handleLoadMore() {
    if (this.isLoading || !this.hasMore || !this.lastId) {
      return;
    }

    this.isLoading = true;

    try {
      const page = await getClients({
        saIds: this.selectedSas,
        lastId: this.lastId
      });
      const incomingRows = Array.isArray(page?.rows) ? page.rows : [];

      this.clients = [...this.clients, ...incomingRows];
      this.hasMore = Boolean(page?.hasMore);
      if (incomingRows.length > 0) {
        this.lastId = incomingRows[incomingRows.length - 1].id;
      }

      console.log("lignes totales :", this.clients.length);
    } catch (error) {
      console.error("loadMore error:", JSON.stringify(error), error);
    } finally {
      this.isLoading = false;
    }
  }
}
