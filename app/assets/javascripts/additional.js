var formChanges;
// --------- avoid unsaved modal --------

var confirmLeavePage = false;
window.onbeforeunload = askConfirm;
function askConfirm(){
  if (confirmLeavePage != false){
      return confirmLeavePage;
  }
}

// --------- declarations ---------

var autoSaveFun = function autosave() {
  $('form.autosave').each(function(index) {
    if(formChanges[index] && !$(this).hasClass('no-autosave')){
      $(this).ajaxSubmit(function(data) {
        confirmLeavePage = false;
        formChanges[index] = false;
        if(data && data.new_url) this.attr('action', data.new_url).attr('method', 'patch');
        window.SnackBar({message: "<i class='far fa-save'></i>", position: "tr", dismissible: false, timeout: 2000});
      }.bind($(this)))
    }
  });
}

var setModalPositioning = function modalPosition(){
  let num_open = $(".modal.show").length;
  $(".modal-backdrop.show").css('opacity', 0.5/num_open);
  $.each($(".modal.show").toArray().sort((a, b) => a.getAttribute('data-depth') - b.getAttribute('data-depth')), function(i, v) {
    $(v).css({width: (100/num_open)+'%', marginLeft: ((100/num_open)*i)+'%'});
  });
}

function timeoutReload(location_hash, time=300){
  console.log("timeout reloading running");
  if(location_hash){
    location.hash = location_hash;
  } else {
    location.hash = '';
  }
  setTimeout(function(){
    // if(location_hash) 
      window.location.reload(true);
    // else window.location.href = window.location.href;
  }, time)
}

function saveForm(form, input_for_id=null, callback=null) {
  var id;
  console.log("form", form, input_for_id);
  confirmLeavePage = false;
  form.ajaxSubmit(function(data) {
    if(data && data.new_url) {form.attr('action', data.new_url).attr('method', 'patch')};
    window.SnackBar({message: "<i class='far fa-save'></i>", position: "tr", dismissible: false, timeout: 2000});
    console.log("record id", data.id);
    if(input_for_id) input_for_id.val(data.id).change();
    if(callback != null) callback();
  })
}

function saveAllForms() {
  $('form.autosave').each(function() {
    saveForm($(this));
  });
}

function saveBeforeModalForms() {
  $('form.autosave.save-before-modals').each(function() {
      saveForm($(this));
    })
}

function createModalListeners(selector) {
  $(selector).on('shown.bs.modal', setModalPositioning);
  $(selector).each(function() {
    if($(this).data('depth') < 1) $(this).on('shown.bs.modal', function() {
      saveBeforeModalForms();
    });
  });
  $(selector).on('hidden.bs.modal', setModalPositioning);
}

function reenableButton(btn){
  console.log("functin urnning", btn);
  btn.prop("disabled", false).find("i").remove();
}

// --------- rdy ---------

$(function() {
  addEventListener("trix-change", function(event){
    formChanges[$('form.autosave').index($(event.target).closest('form.autosave'))] = true;
  });
  setTimeout(function() {

    $("button.disable-on-click").on("click", function() {
      $(this).prop("disabled", true).prepend("<i class='fas fa-spinner fa-pulse me-2'></i>");
    });

    $('form.autosave').each(function(index) {
      if(!$(this).hasClass('block-submit')){
        let form = $(this);
        $(this).ajaxForm({
          success: function(data, x, y, form) {
            confirmLeavePage = false;
            formChanges[index] = false;
            if(data && data.new_url) form.attr('action', data.new_url).attr('method', 'patch');
            window.SnackBar({message: "<i class='far fa-save'></i>", position: "tr", dismissible: false, timeout: 2000});
            if(form.hasClass("base-form")) $('.adjacent-base-form').each(function() {
              saveForm($(this));
            })
          }
        });
      }
    });
    $('.modal').modal({backdrop: 'static', keyboard: false})  

    formChanges = $('form.autosave').map(function() { return false; });

    $('form.autosave').each(function(index) {
      $(this).find('input, select, textarea').change(function() {
        formChanges[index] = true;
      });
    });
      
    $("textarea").each(function () {
      $(this).css("height", Math.max(38, this.scrollHeight) + "px").css('overflow-y','hidden');
    }).on("input", function () {
      var confirmLeavePage = "Are you sure you want to exit this page, you have unsaved changes...";
      this.style.height = "auto";
      this.style.height = (Math.max(38, this.scrollHeight)) + "px";
    });

    $("textarea.one-line").keydown(function(e){
      if (e.keyCode == 13 && !e.shiftKey) e.preventDefault();
    });

    setInterval(autoSaveFun,4000);

  }, 250);
 
  $('[data-bs-toggle="popover"]').popover();

  createModalListeners(".modal");
  if($(location.hash).hasClass("modal")) setTimeout(function() {
    if($(location.hash).find('span.second-modal').length > 0){
      $($(location.hash).find('span.second-modal').data("other-render")).modal('show');
    }
    $(location.hash).modal('show');
  }, 100);

});

// -------- Tom Select presets --------

var ts_sort_text_asc_max_null = {
  sortField: {
    field: "text",
    direction: "asc"
  },
  maxItems: null,
  maxOptions: null,
  closeAfterSelect: true,
  hidePlaceholder: true,
  onDropdownClose: function(d) {
    $("*:focus").blur();
  },
  hideSelected: false,
};

var ts_max_null = {
  maxItems: null,
  maxOptions: null,
  closeAfterSelect: true,
  hidePlaceholder: true,
  onDropdownClose: function(d) {
    $("*:focus").blur();
  },
  hideSelected: false,
};

var ts_max_1 = {
  maxItems: 1,
  maxOptions: null,
  hidePlaceholder: true,
};

var ts_sort_text_asc_max_1 = {
  sortField: {
    field: "text",
    direction: "asc"
  },
  maxItems: 1,
  maxOptions: null,
  hidePlaceholder: true,
};

var ts_sort_text_asc_max_1_create = {
  sortField: {
    field: "text",
     direction: "asc"
  },
  maxItems: 1,
  create: true,
  maxOptions: null,
  hidePlaceholder: true,
};


// ----   AG Grid functions -------
function autoSizeAll(gridOpt, skipHeader) {
  const allColumnIds = [];
  gridOpt.columnApi.getAllColumns().forEach((column) => {
    allColumnIds.push(column.getId());
  });

  gridOpt.columnApi.autoSizeColumns(allColumnIds, skipHeader);
}

// ---- Alphabetical order and searching that treat accented letters like their base letter ----
// č sorts with c and é with e, instead of after z; searching "Ceske" finds "České". The rules are
// fixed (English), so every visitor sees the same order whatever their browser language.
var textCollator = new Intl.Collator('en');
// shelfmarks with their numbers in number order: "Cod. 3" before "Cod. 10"
var shelfmarkCollator = new Intl.Collator('en', { numeric: true });
// letters that are not "base letter + accent" in Unicode, so normalize() leaves them as they are
var LETTERS_WITHOUT_ACCENT = { 'ł': 'l', 'Ł': 'L', 'ø': 'o', 'Ø': 'O', 'đ': 'd', 'Đ': 'D', 'ð': 'd', 'Ð': 'D', 'ħ': 'h', 'Ħ': 'H', 'ı': 'i', 'æ': 'ae', 'Æ': 'AE', 'œ': 'oe', 'Œ': 'OE', 'ß': 'ss', 'þ': 'th', 'Þ': 'Th' };

function withoutAccents(text) {
  if (text == null) return text;
  return text.toString().normalize('NFD').replace(/[̀-ͯ]/g, '')
    .replace(/[łŁøØđĐðÐħĦıæÆœŒßþÞ]/g, function (letter) { return LETTERS_WITHOUT_ACCENT[letter]; });
}

// Grid sort order: text alphabetically (as above); anything else as AG Grid's own default
// comparison does it (blanks first, then plain < and >).
function textCompare(a, b) {
  if (typeof a === 'string' && typeof b === 'string') return textCollator.compare(a, b);
  var aMissing = a == null, bMissing = b == null;
  if (aMissing || bMissing) return aMissing && bMissing ? 0 : (aMissing ? -1 : 1);
  if (a.toNumber) a = a.toNumber();
  if (b.toNumber) b = b.toNumber();
  return a > b ? 1 : (a < b ? -1 : 0);
}

function shelfmarkCompare(a, b) {
  return typeof a === 'string' && typeof b === 'string' ? shelfmarkCollator.compare(a, b) : textCompare(a, b);
}

// How the column filters compare text: without case and accents
function accentFreeText(text) {
  return text == null ? null : withoutAccents(text.toString().toLowerCase());
}

// Every grid's options go through here before the grid is built:
//   new agGrid.Grid(div, gridSetup(gridOptions))
// - column sorting and the value lists in the filters use textCompare (columns with their own
//   comparator, e.g. numberSort, keep it)
// - the "Filter grid" box and the column text filters ignore accents (the box's text goes
//   through withoutAccents in each grid's onFilterTextBoxChanged)
function gridSetup(options) {
  var defaults = options.defaultColDef = options.defaultColDef || {};
  if (!defaults.comparator) defaults.comparator = textCompare;
  if (!defaults.getQuickFilterText) {
    defaults.getQuickFilterText = function (params) { return withoutAccents(params.value); };
  }
  (function eachColumn(defs) {
    (defs || []).forEach(function (def) {
      if (def.children) eachColumn(def.children);
      else addAccentFreeFilter(def, defaults);
    });
  })(options.columnDefs);
  if (options.autoGroupColumnDef) addAccentFreeFilter(options.autoGroupColumnDef, {});
  return options;
}

function addAccentFreeFilter(column, defaults) {
  var filter = 'filter' in column ? column.filter : defaults.filter;
  var params = 'filterParams' in column ? column.filterParams : defaults.filterParams;
  var textLike = function (f) { return f === true || f === 'agTextColumnFilter' || f === 'agSetColumnFilter'; };
  var withFormatter = function (p) { return p && p.textFormatter ? p : Object.assign({}, p, { textFormatter: accentFreeText }); };
  if (filter === 'agMultiColumnFilter') {
    // the multi filter's default parts are a text filter and a value list
    var parts = (params && params.filters) || [{ filter: 'agTextColumnFilter' }, { filter: 'agSetColumnFilter' }];
    column.filterParams = Object.assign({}, params, {
      filters: parts.map(function (part) {
        return textLike(part.filter) ? Object.assign({}, part, { filterParams: withFormatter(part.filterParams) }) : part;
      })
    });
  } else if (textLike(filter)) {
    column.filterParams = withFormatter(params);
  }
}

// First order of the grouped rows on the Research and Booklist excerpt grids: manuscripts by
// repository city, then library, then shelfmark; any other grouping alphabetically.
function initialGroupOrder(params) {
  var a = params.nodeA, b = params.nodeB;
  if (a.field == "manuscript.identification" && b.field == "manuscript.identification") {
    var ma = a.allLeafChildren[0].data.manuscript, mb = b.allLeafChildren[0].data.manuscript;
    return textCompare(ma.institution_city, mb.institution_city)
      || textCompare(ma.institution_name, mb.institution_name)
      || shelfmarkCompare(ma.shelfmark, mb.shelfmark);
  }
  return textCompare(a.key || '', b.key || '');
}

function onlyUnique(value, index, self) {
  return self.indexOf(value) == index;
}