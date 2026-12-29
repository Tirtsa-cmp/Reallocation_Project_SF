import { createElement } from "lwc";
import SrResult from "c/srResult";

describe("c-sr-result", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  const mountComponent = (props = {}) => {
    const element = createElement("c-sr-result", { is: SrResult });
    Object.assign(element, {
      clients: [
        { id: "001000000000001AAA", name: "Client 1", mainSaName: "Sa Paris" }
      ],
      columns: [{ label: "Name", fieldName: "name" }],
      ...props
    });
    document.body.appendChild(element);
    return element;
  };

  it("dispatches loadmore when hasMore is true and datatable fires loadmore", async () => {
    const element = mountComponent({ hasMore: true, isLoading: false });
    const handler = jest.fn();
    element.addEventListener("loadmore", handler);

    const datatable = element.shadowRoot.querySelector("lightning-datatable");
    expect(datatable.enableInfiniteLoading).toBe(true);
    expect(datatable.showRowNumberColumn).toBe(true);

    datatable.dispatchEvent(new CustomEvent("loadmore"));
    await Promise.resolve();

    expect(handler).toHaveBeenCalledTimes(1);
  });

  it("disables infinite loading and does not dispatch loadmore when hasMore is false", async () => {
    const element = mountComponent({ hasMore: false, isLoading: false });
    const handler = jest.fn();
    element.addEventListener("loadmore", handler);

    const datatable = element.shadowRoot.querySelector("lightning-datatable");
    expect(datatable.enableInfiniteLoading).toBe(false);

    datatable.dispatchEvent(new CustomEvent("loadmore"));
    await Promise.resolve();

    expect(handler).not.toHaveBeenCalled();
  });

  it("does not dispatch loadmore while isLoading is true", async () => {
    const element = mountComponent({ hasMore: true, isLoading: true });
    const handler = jest.fn();
    element.addEventListener("loadmore", handler);

    const datatable = element.shadowRoot.querySelector("lightning-datatable");
    datatable.dispatchEvent(new CustomEvent("loadmore"));
    await Promise.resolve();

    expect(handler).not.toHaveBeenCalled();
  });
});
