(function () {
  var tema = null;
  try {
    tema = localStorage.getItem("tema");
  } catch (erro) {}
  if (tema === "claro") {
    document.documentElement.dataset.tema = "claro";
    document.querySelector('meta[name="theme-color"]').content = "#fafafc";
  }
})();
