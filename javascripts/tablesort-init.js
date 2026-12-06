(function () {
  function initTables() {
    if (typeof Tablesort === "undefined") return;

    document.querySelectorAll("article table:not([class])").forEach(function (table) {
      if (table.dataset.tablesortInit === "true") return;
      table.dataset.tablesortInit = "true";

      new Tablesort(table);

      var tbody = table.querySelector("tbody");
      if (!tbody) return;
      var rows = Array.from(tbody.querySelectorAll("tr"));
      if (rows.length < 5) return;

      var wrapper = table.closest(".md-typeset__scrollwrap") || table.closest(".md-typeset__table") || table;
      if (wrapper.previousElementSibling && wrapper.previousElementSibling.classList.contains("table-filter-bar")) {
        return;
      }

      var bar = document.createElement("div");
      bar.className = "table-filter-bar";

      var input = document.createElement("input");
      input.type = "search";
      input.className = "table-filter-input";
      input.placeholder = "Filter table (service, namespace, storage, node)...";
      input.setAttribute("aria-label", "Filter table rows");

      var count = document.createElement("span");
      count.className = "table-filter-count";
      count.textContent = rows.length + " rows";

      input.addEventListener("input", function () {
        var query = input.value.trim().toLowerCase();
        var visible = 0;

        rows.forEach(function (row) {
          var match = !query || row.textContent.toLowerCase().indexOf(query) !== -1;
          row.style.display = match ? "" : "none";
          if (match) visible += 1;
        });

        count.textContent = query
          ? visible + " / " + rows.length + " rows"
          : rows.length + " rows";
      });

      bar.appendChild(input);
      bar.appendChild(count);
      wrapper.parentNode.insertBefore(bar, wrapper);
    });
  }

  if (typeof document$ !== "undefined") {
    document$.subscribe(initTables);
  } else {
    document.addEventListener("DOMContentLoaded", initTables);
  }
})();
