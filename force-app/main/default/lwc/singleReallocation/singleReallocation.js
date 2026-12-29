import { LightningElement, wire } from "lwc";

// 1. Les imports : un par méthode Apex utilisée
import getStoreOptions from "@salesforce/apex/ReallocationController.getStoreOptions";
import getSalesAssociateOptions from "@salesforce/apex/ReallocationController.getSalesAssociateOptions";
import getCountryOptions from "@salesforce/apex/ReallocationController.getCountryOptions";
import getClientStoreOptions from "@salesforce/apex/ReallocationController.getClientStoreOptions";
import getClients from "@salesforce/apex/ReallocationController.getClients";

/** Container of the single client reallocation screen. */
export default class SingleReallocation extends LightningElement {
  selectedCountries = [];
  selectedStores = [];
  selectedSas = [];
  selectedSegments = [];
  selectedClientCountries = [];
  selectedMainBoutiqueIds = [];
  excludeRecentReallocations = false;
  searchTerm = "";
  clients = [];
  hasMore = false;
  hasSearched = false;
  isSearching = false;
  isLoading = false;
  requestId = 0;

  clientCountryOptions = [];
  clientStoreOptions = [];

  @wire(getCountryOptions)
  wiredCountryOptions({ data, error }) {
    if (data) {
      this.clientCountryOptions = data;
    } else if (error) {
      this.clientCountryOptions = [];
      console.error("getCountryOptions error", error);
    }
  }

  // Boutiques principales des clients pour les SA sélectionnés
  @wire(getClientStoreOptions, { saIds: "$selectedSas" })
  wiredClientStoreOptions({ data, error }) {
    if (data) {
      this.clientStoreOptions = data;
    } else if (error) {
      this.clientStoreOptions = [];
      console.error("getClientStoreOptions error", error);
    }
  }

  // 3. Un @wire par liste (barre supérieure)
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

  get lastClientId() {
    if (this.clients.length === 0) {
      return null;
    }
    return this.clients[this.clients.length - 1].id;
  }

  get currentFilter() {
    return {
      segments: this.selectedSegments ?? [],
      clientCountries: this.selectedClientCountries ?? [],
      mainBoutiqueIds: this.selectedMainBoutiqueIds ?? [],
      excludeRecentReallocations: Boolean(this.excludeRecentReallocations),
      searchTerm: this.searchTerm ?? ""
    };
  }

  handleFilterChange(event) {
    const detail = event.detail ?? {};
    if (Object.prototype.hasOwnProperty.call(detail, "segments")) {
      this.selectedSegments = detail.segments ?? [];
    }
    if (Object.prototype.hasOwnProperty.call(detail, "clientCountries")) {
      this.selectedClientCountries = detail.clientCountries ?? [];
    }
    if (Object.prototype.hasOwnProperty.call(detail, "mainBoutiqueIds")) {
      this.selectedMainBoutiqueIds = detail.mainBoutiqueIds ?? [];
    }
    if (
      Object.prototype.hasOwnProperty.call(detail, "excludeRecentReallocations")
    ) {
      this.excludeRecentReallocations = Boolean(
        detail.excludeRecentReallocations
      );
    }
    if (Object.prototype.hasOwnProperty.call(detail, "searchTerm")) {
      this.searchTerm = detail.searchTerm ?? "";
    }
    this.loadFirstPage();
  }

  // 5. Un gestionnaire par filtre
  handleCountryChange(event) {
    this.requestId += 1;
    this.selectedCountries = event.detail.values ?? [];
    this.selectedStores = [];
    this.selectedSas = [];
    this.resetSearchResultState();
  }

  handleStoreChange(event) {
    this.requestId += 1;
    this.selectedStores = event.detail.values ?? [];
    this.selectedSas = [];
    this.resetSearchResultState();
  }

  handleSaChange(event) {
    this.requestId += 1;
    this.selectedSas = event.detail.values ?? [];
    this.resetSearchResultState();
  }

  handleSearch() {
    this.requestId += 1;
    this.hasSearched = true;
    this.selectedSegments = [];
    this.selectedClientCountries = [];
    this.selectedMainBoutiqueIds = [];
    this.excludeRecentReallocations = false;
    this.searchTerm = "";
    this.loadFirstPage();
  }

  resetSearchResultState() {
    this.selectedSegments = [];
    this.selectedClientCountries = [];
    this.selectedMainBoutiqueIds = [];
    this.excludeRecentReallocations = false;
    this.searchTerm = "";
    this.clients = [];
    this.hasMore = false;
    this.hasSearched = false;
    this.isSearching = false;
    this.isLoading = false;
  }

  async handleLoadMore() {
    if (
      this.isLoading ||
      !this.hasMore ||
      !this.lastClientId ||
      this.selectedSas.length === 0
    ) {
      return;
    }

    const currentRequest = this.requestId;
    this.isLoading = true;

    try {
      const page = await getClients({
        saIds: this.selectedSas,
        filter: this.currentFilter,
        lastId: this.lastClientId
      });
      if (currentRequest !== this.requestId) {
        return;
      }
      const incomingRows = Array.isArray(page?.rows) ? page.rows : [];
      this.clients = [...this.clients, ...incomingRows];
      this.hasMore = Boolean(page?.hasMore);
    } catch (error) {
      if (currentRequest !== this.requestId) {
        return;
      }
      console.error("loadMore error:", JSON.stringify(error), error);
    } finally {
      if (currentRequest === this.requestId) {
        this.isLoading = false;
      }
    }
  }

  async loadFirstPage() {
    if (this.selectedSas.length === 0) {
      this.resetSearchResultState();
      return;
    }

    const currentRequest = ++this.requestId;
    this.isSearching = true;
    this.clients = [];
    this.hasMore = false;

    try {
      const page = await getClients({
        saIds: this.selectedSas,
        filter: this.currentFilter,
        lastId: null
      });
      if (currentRequest !== this.requestId) {
        return;
      }
      this.clients = Array.isArray(page?.rows) ? page.rows : [];
      this.hasMore = Boolean(page?.hasMore);
    } catch (error) {
      if (currentRequest !== this.requestId) {
        return;
      }
      console.error("loadFirstPage error:", JSON.stringify(error), error);
    } finally {
      if (currentRequest === this.requestId) {
        this.isSearching = false;
      }
    }
  }
}
