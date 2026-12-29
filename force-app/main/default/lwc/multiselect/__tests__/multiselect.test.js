import { createElement } from "lwc";
import Multiselect from "c/multiselect";

const ROWS = [
  { label: "France", value: "FRA" },
  { label: "Japan", value: "JPN" },
  { label: "Italy", value: "ITA" }
];

function createComponent() {
  const element = createElement("c-multiselect", { is: Multiselect });
  element.componentId = "country";
  element.label = "Country";
  element.placeholder = "All Countries";
  element.rows = ROWS;
  document.body.appendChild(element);
  return element;
}

async function openList(element) {
  element.shadowRoot.querySelector('[data-id="toggle"]').click();
  await Promise.resolve();
}

function checkboxes(element) {
  return Array.from(
    element.shadowRoot.querySelectorAll("lightning-input[data-value]")
  );
}

async function check(element, value) {
  const checkbox = checkboxes(element).find(
    (box) => box.dataset.value === value
  );
  checkbox.checked = true;
  checkbox.dispatchEvent(new CustomEvent("change"));
  await Promise.resolve();
}

async function search(element, term) {
  const input = element.shadowRoot.querySelector('[data-id="search"]');
  input.value = term;
  input.dispatchEvent(new CustomEvent("change"));
  await Promise.resolve();
}

function summary(element) {
  return element.shadowRoot.querySelector('[data-id="toggle"] span')
    .textContent;
}

describe("c-multiselect", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("shows the placeholder when nothing is selected", () => {
    const element = createComponent();

    expect(summary(element)).toBe("All Countries");
  });

  it("sends the selected values and shows their labels", async () => {
    const element = createComponent();
    const handler = jest.fn();
    element.addEventListener("change", handler);

    await openList(element);
    await check(element, "JPN");

    expect(handler).toHaveBeenCalledTimes(1);
    expect(handler.mock.calls[0][0].detail).toEqual({
      componentId: "country",
      values: ["JPN"]
    });
    expect(summary(element)).toBe("Japan");
  });

  it("selects every row with Select All and clears them with Deselect All", async () => {
    const element = createComponent();

    await openList(element);
    element.shadowRoot.querySelector('[data-id="select-all"]').click();
    await Promise.resolve();
    expect(summary(element)).toBe("France; Japan; Italy");

    element.shadowRoot.querySelector('[data-id="deselect-all"]').click();
    await Promise.resolve();
    expect(summary(element)).toBe("All Countries");
  });

  it("hides the rows that do not match the search and selects only the visible ones", async () => {
    const element = createComponent();

    await openList(element);
    await search(element, "ja");
    const items = Array.from(
      element.shadowRoot.querySelectorAll('[data-role="item"]')
    );
    expect(items.map((item) => item.classList.contains("slds-hide"))).toEqual([
      true,
      false,
      true
    ]);

    element.shadowRoot.querySelector('[data-id="select-all"]').click();
    await Promise.resolve();
    expect(summary(element)).toBe("France; Japan; Italy");
  });

  it("clears the selection when the rows change", async () => {
    const element = createComponent();
    await openList(element);
    await check(element, "FRA");

    element.rows = [{ label: "Spain", value: "ESP" }];
    await Promise.resolve();

    expect(summary(element)).toBe("All Countries");
  });
});
