import { LightningElement, api } from "lwc";

const VALID_ICON_SIZES = new Set([
  "xx-small",
  "x-small",
  "small",
  "medium",
  "large"
]);

export default class HeaderCard extends LightningElement {
  @api h1 = "";
  @api h2 = "";
  @api icon = "";
  @api iconSize = "medium";
  @api backgroundColor = "#ffffff";
  @api border = false;
  @api iconBackgroundColor = "#f3f3f3";
  @api verticalSpacing = "medium";

  _stylesApplied = false;

  get normalizedBorder() {
    if (typeof this.border === "boolean") {
      return this.border;
    }
    return String(this.border).toLowerCase() !== "false";
  }

  get normalizedIconSize() {
    return VALID_ICON_SIZES.has(this.iconSize) ? this.iconSize : "medium";
  }

  get normalizedSpacing() {
    return this.verticalSpacing === "small" ? "small" : "medium";
  }

  get iconAltText() {
    return this.h1 || this.h2 || this.icon || "Header icon";
  }

  get containerClass() {
    const classes = ["header-card"];
    classes.push(
      this.normalizedBorder
        ? "header-card--bordered"
        : "header-card--borderless"
    );
    classes.push(
      this.normalizedSpacing === "small"
        ? "header-card--spacing-small"
        : "header-card--spacing-medium"
    );
    return classes.join(" ");
  }

  get iconWrapperClass() {
    return "slds-media__figure header-card__icon-wrapper";
  }

  renderedCallback() {
    const hostStyle = this.template.host.style;
    hostStyle.setProperty(
      "--header-card-bg",
      this.backgroundColor || "#ffffff"
    );
    hostStyle.setProperty(
      "--header-card-icon-bg",
      this.iconBackgroundColor || "transparent"
    );
    this._stylesApplied = true;
  }
}
