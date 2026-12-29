$(function() {
  $("#expand-nav").click(function() {
    var menu = $("#page-nav").toggleClass("shown");
    var expanded = menu.hasClass("shown");
    menu.prop("inert", !expanded);
    $(this).attr("aria-expanded", String(expanded));
  });

  $(window).scroll(function() {
    var nav = $("nav.floating");
    if ($(window).scrollTop() > 84) {
      nav.addClass("pinned");
    } else {
      nav.removeClass("pinned");
    }
  });

  // Reflow once the actual text and illustrations have been measured.
  $(window).on("resize load", refreshAsides);
  if (document.fonts) document.fonts.ready.then(refreshAsides);
  refreshAsides();
});

function refreshAsides() {
  var asides = $("aside");
  if (!asides.length) return;

  // Use the same media query as the stylesheet. Inline notes need no offsets.
  if (window.matchMedia("(max-width: 960px)").matches) {
    asides.css("top", "");
    return;
  }

  // Leave room in the margin for code locations and full-width diagrams.
  var gap = 12;
  var obstacles = $("article .source-file, article img.wide").map(function() {
    var top = $(this).offset().top;
    return {top: top - gap, bottom: top + $(this).outerHeight() + gap};
  }).get();
  var start = $("article").offset().top;
  var nextTop = start;

  asides.each(function() {
    var aside = $(this);
    var anchor = $("span[name='" + aside.attr("name") + "']");
    if (!anchor.length) return;

    var image = aside.find("img.above");
    var above = image.length ? image.outerHeight(true) : 0;
    var height = aside.outerHeight() + above;
    var top = anchor.offset().top - above - 6;
    if (aside.hasClass("bottom")) top += 29 - aside.outerHeight();

    // Chinese text can wrap differently from the original. Use the nearest
    // free space, keeping notes in reading order.
    top = Math.max(top, nextTop);
    for (var box of obstacles) {
      if (top + height <= box.top) break;
      if (top < box.bottom) {
        var before = box.top - height;
        if (before >= nextTop && top - before < box.bottom - top) {
          top = before;
          break;
        }
        top = box.bottom;
      }
      nextTop = Math.max(nextTop, box.bottom);
    }
    aside.css("top", (top + above - start) + "px");
    nextTop = top + height + gap;
  });
}
