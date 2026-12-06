(function () {
  function initDetailsToggle() {
    var detailsList = Array.from(document.querySelectorAll("article.md-content__inner details"));
    if (detailsList.length < 2) return;

    var article = document.querySelector("article.md-content__inner");
    if (!article || article.querySelector(".details-toggle-btn")) return;

    var btn = document.createElement("button");
    btn.type = "button";
    btn.className = "details-toggle-btn";

    var iconSvg =
      '<svg class="details-toggle-icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true">' +
      '<path fill="currentColor" d="M7.41 8.58 12 13.17l4.59-4.59L18 10l-6 6-6-6z"/>' +
      "</svg>";

    var labelSpan = document.createElement("span");
    btn.innerHTML = iconSvg;
    btn.appendChild(labelSpan);

    function updateLabel() {
      var allOpen = detailsList.every(function (d) { return d.open; });
      labelSpan.textContent = (allOpen ? "Collapse all (" : "Expand all (") + detailsList.length + ")";
      btn.setAttribute("aria-expanded", String(allOpen));
      btn.classList.toggle("is-expanded", allOpen);
    }

    btn.addEventListener("click", function () {
      var allOpen = detailsList.every(function (d) { return d.open; });
      detailsList.forEach(function (d) { d.open = !allOpen; });
      updateLabel();
    });

    detailsList.forEach(function (d) {
      d.addEventListener("toggle", updateLabel);
    });

    updateLabel();

    var firstDetails = detailsList[0];
    var heading = null;
    var el = firstDetails.previousElementSibling;
    while (el) {
      if (el.tagName === "H2") {
        heading = el;
        break;
      }
      el = el.previousElementSibling;
    }

    if (heading) {
      var row = document.createElement("div");
      row.className = "details-heading-row";
      heading.parentNode.insertBefore(row, heading);
      row.appendChild(heading);
      row.appendChild(btn);
    } else {
      var bar = document.createElement("div");
      bar.className = "details-toggle-bar";
      bar.appendChild(btn);
      article.insertBefore(bar, firstDetails);
    }

    function openTargetDetails() {
      var hash = window.location.hash;
      if (!hash || hash.length < 2) return;
      var target = document.getElementById(decodeURIComponent(hash.slice(1)));
      if (!target) return;
      var parentDetails = target.closest("details");
      if (parentDetails) {
        parentDetails.open = true;
        updateLabel();
      }
    }

    openTargetDetails();
    window.addEventListener("hashchange", openTargetDetails);
  }

  if (typeof document$ !== "undefined") {
    document$.subscribe(initDetailsToggle);
  } else {
    document.addEventListener("DOMContentLoaded", initDetailsToggle);
  }
})();
