/* Online, hybrid or in person: read from each meeting's own tags and written on its row as data-kind, so theme.css can
   give the three their colour and shape. The words stay on the row either way. It keeps nothing and fetches nothing. */
(function () {
  "use strict";
  var KINDS = ["hybrid", "in-person", "online"];
  function mark() {
    var rows = document.querySelectorAll(".cal-item:not([data-kind])");
    for (var i = 0; i < rows.length; i++) {
      var tags = rows[i].querySelectorAll(".cal-tag"), words = [];
      for (var j = 0; j < tags.length; j++) words.push(tags[j].textContent);
      rows[i].setAttribute("data-kind", KINDS.filter(function (k) { return words.indexOf(k) >= 0; })[0] || "other");
    }
  }
  mark();
  ["cal-list", "cal-month"].forEach(function (id) {
    var box = document.getElementById(id);
    if (box && window.MutationObserver) new MutationObserver(mark).observe(box, { childList: true, subtree: true });
  });
})();
