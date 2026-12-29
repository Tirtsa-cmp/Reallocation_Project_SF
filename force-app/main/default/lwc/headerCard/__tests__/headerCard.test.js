import { createElement } from "lwc";
import HeaderCard from "c/headerCard";

describe("c-header-card", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("renders h1, h2, and icon when provided", async () => {
    const element = createElement("c-header-card", {
      is: HeaderCard
    });
    element.h1 = "Single Client Reallocation";
    element.h2 = "Filter and reassign clients";
    element.icon = "standard:account";
    document.body.appendChild(element);

    await Promise.resolve();

    expect(element.shadowRoot.querySelector("h1").textContent).toBe(
      "Single Client Reallocation"
    );
    expect(element.shadowRoot.querySelector("h2").textContent).toBe(
      "Filter and reassign clients"
    );
    expect(element.shadowRoot.querySelector("lightning-icon")).not.toBeNull();
  });

  it("applies borderless class when border is false", async () => {
    const element = createElement("c-header-card", {
      is: HeaderCard
    });
    element.h1 = "Header";
    element.border = "false";
    document.body.appendChild(element);

    await Promise.resolve();

    const container = element.shadowRoot.querySelector(".header-card");
    expect(container.classList.contains("header-card--borderless")).toBe(true);
  });
});
