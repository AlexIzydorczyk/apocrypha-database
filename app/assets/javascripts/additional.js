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
// - the grids' "edit" / "delete" / "display" text buttons are drawn as icon buttons
// - when the grid is ready, automatically sized columns stop at 320px and stretch to fill
//   any empty space (fitGridColumns)
function gridSetup(options) {
  var defaults = options.defaultColDef = options.defaultColDef || {};
  if (!defaults.comparator) defaults.comparator = textCompare;
  if (!defaults.getQuickFilterText) {
    defaults.getQuickFilterText = function (params) { return withoutAccents(params.value); };
  }
  // the grids' rows carry some text HTML-escaped ("Ge&#39;ez"); show it as text ("Ge'ez")
  if (!defaults.valueFormatter) defaults.valueFormatter = escapedTextFormatter;
  (function eachColumn(defs) {
    (defs || []).forEach(function (def) {
      if (def.children) eachColumn(def.children);
      else {
        addAccentFreeFilter(def, defaults);
        if (typeof def.cellRenderer === 'function') def.cellRenderer = withIconButtons(def.cellRenderer);
      }
    });
  })(options.columnDefs);
  if (options.autoGroupColumnDef) addAccentFreeFilter(options.autoGroupColumnDef, {});
  var firstDataRendered = options.onFirstDataRendered;
  options.onFirstDataRendered = function (event) {
    if (firstDataRendered) firstDataRendered.call(this, event);
    setTimeout(function () { fitGridColumns(options); }, 0);
  };
  return options;
}

// Cell text that arrived HTML-escaped, shown as the characters it stands for. Anything without
// an entity is left to AG Grid as before (null means "show the value itself").
var entityDecoder = document.createElement('textarea');
function escapedTextFormatter(params) {
  var value = params.value;
  if (typeof value !== 'string' || value.indexOf('&') < 0) return null;
  return decodeEntities(value);
}
function decodeEntities(text) {
  entityDecoder.innerHTML = text == null ? '' : String(text);
  return entityDecoder.value;
}

// ---- yes/no columns as checkboxes ----
// The rows carry "true" / "false". Editors tick or untick the box, which changes the value like
// any other edit (the grid's onCellValueChanged saves it); everyone else sees a tick for yes.
// The column filter lists Yes / No.
//   { headerName: "Italicized?", field: "italicized", ...checkboxColumn(isEditor) }
function checkboxColumn(canEdit) {
  return {
    editable: false,
    cellRenderer: checkboxRenderer,
    cellRendererParams: { canEdit: canEdit },
    filter: 'agSetColumnFilter',
    filterParams: { valueFormatter: function (params) { return isTrue(params.value) ? 'Yes' : 'No'; } },
    valueFormatter: function (params) { return isTrue(params.value) ? 'Yes' : 'No'; },
    getQuickFilterText: function () { return ''; },
  };
}
function isTrue(value) {
  return value === true || value === 'true';
}
function checkboxRenderer(params) {
  if (!params.data) return '';
  var checked = isTrue(params.value), label = params.colDef.headerName;
  if (!params.canEdit) {
    return checked ? "<i class='fa-solid fa-check grid-check-icon' title='Yes' aria-label='Yes'></i>" : '';
  }
  var box = document.createElement('input');
  box.type = 'checkbox';
  box.className = 'form-check-input grid-check';
  box.checked = checked;
  box.title = label;
  box.setAttribute('aria-label', label);
  box.addEventListener('change', function () {
    params.node.setDataValue(params.column.getColId(), box.checked ? 'true' : 'false');
  });
  return box;
}

// ---- row action buttons as icons ----
var ACTION_ICONS = {
  edit: ['fa-pen', 'Edit'],
  delete: ['fa-trash-can', 'Delete'],
  display: ['fa-eye', 'Show'],
};
function iconButtons(html) {
  return html.replace(/<(a|button)\b([^>]*?)class='btn btn-outline-(secondary|danger|primary) btn-sm'([^>]*)>\s*(edit|Edit|delete|display)\s*<\/\1>/g, function (match, tag, before, kind, after, word) {
    var icon = ACTION_ICONS[word.toLowerCase()];
    return "<" + tag + before + "class='btn btn-outline-" + kind + " btn-sm icon-btn'" + after + " title='" + icon[1] + "' aria-label='" + icon[1] + "'>" +
      "<i class='fa-solid " + icon[0] + "' aria-hidden='true'></i></" + tag + ">";
  });
}
function withIconButtons(renderer) {
  return function (params) {
    var html = renderer.apply(this, arguments);
    return typeof html === 'string' ? iconButtons(html) : html;
  };
}

// Column widths after the first rows are drawn: the grids size their columns to the text shown,
// which made long names very wide and pushed other columns off screen. Cap those at 320px (they
// can still be dragged wider) and, when the columns don't fill the grid, stretch them to fit.
// Pinned columns (Actions) keep their width. A saved grid configuration keeps its own widths.
function fitGridColumns(options) {
  var colApi = options.columnApi, api = options.api;
  if (!colApi || !api || window.hasSavedGridState) return;
  var columns = colApi.getAllDisplayedColumns();
  var unpinned = columns.filter(function (c) { return !c.isPinned(); });
  unpinned.forEach(function (c) { if (c.getActualWidth() > 320) colApi.setColumnWidth(c, 320); });
  var range = api.getHorizontalPixelRange();
  var visible = range ? range.right - range.left : 0;
  var used = unpinned.reduce(function (sum, c) { return sum + c.getActualWidth(); }, 0);
  if (visible && used < visible) {
    var pinned = columns.filter(function (c) { return c.isPinned(); }).map(function (c) {
      return { key: c.getColId(), minWidth: c.getActualWidth(), maxWidth: c.getActualWidth() };
    });
    api.sizeColumnsToFit({ columnLimits: pinned });
  }
}

// A web address in a grid cell shown as a small link icon (the address shows on hover).
// cellRendererParams: { label: 'VIAF record', urlFor: function (value) { return url } }
// Text typed with formatting (incipits, colophons, notes...) is stored as HTML. safeHtml keeps
// that formatting and removes everything else (scripts, event handlers, styles, unknown tags),
// so nothing saved in a record can run in a visitor's browser. Same list as RichText (Ruby).
var SAFE_HTML_OPTIONS = {
  ALLOWED_TAGS: ['div', 'p', 'br', 'b', 'strong', 'i', 'em', 'u', 's', 'del', 'sup', 'sub', 'span', 'ul', 'ol', 'li', 'blockquote', 'a'],
  ALLOWED_ATTR: ['href'],
  ALLOWED_URI_REGEXP: /^(?:https?:|mailto:|\/(?!\/))/i,
};
function safeHtml(html) {
  if (html === null || html === undefined) return '';
  html = Array.isArray(html) ? html.join(',') : String(html);
  // without "<" there are no tags, only text (most values)
  return html.indexOf('<') < 0 ? html : DOMPurify.sanitize(html, SAFE_HTML_OPTIONS);
}

// A link address that is safe to open: http(s) or a path on this site (never javascript: etc.).
function safeUrl(url) {
  url = url == null ? '' : String(url).trim();
  return /^https?:\/\//i.test(url) || /^\/(?!\/)/.test(url) ? url : null;
}

// Sends a form request (delete, put...) the way a Rails button_to form does, with the page's
// security token. Grids use it for row actions instead of a hidden form per row, which made the
// pages up to 1 MB larger.
function submitRequest(url, method) {
  var form = document.createElement('form');
  form.method = 'post';
  form.action = url;
  form.style.display = 'none';
  var add = function(name, value) {
    var input = document.createElement('input');
    input.type = 'hidden'; input.name = name; input.value = value;
    form.appendChild(input);
  };
  if (method && method.toLowerCase() !== 'post') add('_method', method.toLowerCase());
  var token = document.querySelector('meta[name="csrf-token"]');
  if (token) add('authenticity_token', token.content);
  document.body.appendChild(form);
  form.submit();
}

function escapeHtml(text) {
  var span = document.createElement('span');
  span.textContent = text == null ? '' : String(text);
  return span.innerHTML;
}

function richTextRender(params) {
  return safeHtml(params.value);
}

// One link per value, labelled with cellRendererParams.display_text or the site's name.
function linkRenderer(params) {
  return [].concat(params.value || []).map(function(value) {
    var url = safeUrl(value);
    if (!url) return '';
    var a = document.createElement('a');
    a.href = url;
    a.target = 'blank';
    a.textContent = params.display_text || a.hostname;
    return a.outerHTML;
  }).filter(function(s) { return s; }).join(', ');
}

function linkIconRenderer(params) {
  var value = params.value == null ? '' : String(params.value).trim();
  if (!value) return '';
  var url = params.urlFor ? params.urlFor(value) : value;
  if (!url || !/^https?:\/\//i.test(url)) return value;
  var a = document.createElement('a');
  a.href = url; a.target = '_blank'; a.rel = 'noopener'; a.className = 'cell-link-icon';
  a.title = url; a.setAttribute('aria-label', (params.label || 'Open link') + ' (opens in a new tab)');
  a.innerHTML = "<i class='fa-solid fa-arrow-up-right-from-square' aria-hidden='true'></i>";
  if (params.text) a.insertAdjacentText('beforeend', ' ' + params.text);
  return a.outerHTML;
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

// ---- "Edit" buttons next to dropdowns (institutions/_edit_button) ----
// Each opens the dialog for the record saved with the page, so it is hidden while the dropdown
// shows a different record.
function syncEditButtons() {
  document.querySelectorAll('[data-edit-for]').forEach(function (button) {
    var select = document.querySelector(button.dataset.editFor);
    button.hidden = !select || select.value !== button.dataset.recordId;
  });
}
$(document).on('change', 'select', syncEditButtons);
$(syncEditButtons);

// ---- Date filter with a list of the dates that occur in the column ----
// Used for "Period from" / "Period to": pick a year from the list instead of typing one.
// filterParams.bound: 'from' starts on "this year or later", 'to' on "this year or earlier";
// either comparison can be picked. The filter model is the same as AG Grid's number filter
// ({filterType: 'number', type: 'greaterThanOrEqual', filter: 1301}), so saved grid views
// that filtered these columns with the old number filter keep working.
function PeriodFilter() {}
PeriodFilter.TYPES = { greaterThanOrEqual: 'This year or later', lessThanOrEqual: 'This year or earlier' };
PeriodFilter.prototype.init = function (params) {
  var self = this;
  this.params = params;
  this.type = params.bound === 'to' ? 'lessThanOrEqual' : 'greaterThanOrEqual';
  this.value = null;
  this.gui = document.createElement('div');
  this.gui.className = 'period-filter';
  this.typeSelect = document.createElement('select');
  this.typeSelect.className = 'form-select form-select-sm mb-2';
  this.typeSelect.setAttribute('aria-label', 'Comparison');
  Object.keys(PeriodFilter.TYPES).forEach(function (type) {
    self.typeSelect.add(new Option(PeriodFilter.TYPES[type], type));
  });
  this.valueSelect = document.createElement('select');
  this.valueSelect.className = 'form-select form-select-sm';
  this.valueSelect.setAttribute('aria-label', 'Year');
  this.gui.appendChild(this.typeSelect);
  this.gui.appendChild(this.valueSelect);
  this.typeSelect.addEventListener('change', function () { self.type = self.typeSelect.value; self.params.filterChangedCallback(); });
  this.valueSelect.addEventListener('change', function () {
    self.value = self.valueSelect.value === '' ? null : Number(self.valueSelect.value);
    self.params.filterChangedCallback();
  });
  this.fillYears();
};
// a cell's year, or null (blank, or several values joined on a grouped row)
PeriodFilter.prototype.yearOf = function (node) {
  var value = this.params.valueGetter({ node: node, data: node.data, column: this.params.column, colDef: this.params.colDef });
  if (value == null || value === '') return null;
  var year = Number(value);
  return isFinite(year) ? year : null;
};
PeriodFilter.prototype.fillYears = function () {
  var self = this, years = {};
  this.params.api.forEachLeafNode(function (node) {
    var year = self.yearOf(node);
    if (year != null) years[year] = true;
  });
  if (this.value != null) years[this.value] = true;
  this.valueSelect.length = 0;
  this.valueSelect.add(new Option('Any year', ''));
  Object.keys(years).map(Number).sort(function (a, b) { return a - b; }).forEach(function (year) {
    self.valueSelect.add(new Option(String(year), String(year)));
  });
  this.showModel();
};
PeriodFilter.prototype.showModel = function () {
  this.typeSelect.value = this.type;
  this.valueSelect.value = this.value == null ? '' : String(this.value);
};
PeriodFilter.prototype.getGui = function () { return this.gui; };
PeriodFilter.prototype.isFilterActive = function () { return this.value != null; };
PeriodFilter.prototype.doesFilterPass = function (params) {
  // grouped rows pass when one of their rows does (AG Grid then checks those rows)
  if (params.node.group) return false;
  var year = this.yearOf(params.node);
  if (year == null) return false;
  return this.type === 'lessThanOrEqual' ? year <= this.value : year >= this.value;
};
PeriodFilter.prototype.getModel = function () {
  return this.isFilterActive() ? { filterType: 'number', type: this.type, filter: this.value } : null;
};
PeriodFilter.prototype.setModel = function (model) {
  var condition = model && (model.condition1 || model.conditions && model.conditions[0] || model);
  var year = condition ? Number(condition.filter) : NaN;
  this.value = condition && condition.filter != null && isFinite(year) ? year : null;
  if (condition && PeriodFilter.TYPES[condition.type]) this.type = condition.type;
  this.fillYears();
};
PeriodFilter.prototype.getModelAsString = function (model) {
  return model ? (model.type === 'lessThanOrEqual' ? '≤ ' : '≥ ') + model.filter : '';
};
PeriodFilter.prototype.onNewRowsLoaded = function () { this.fillYears(); };
PeriodFilter.prototype.afterGuiAttached = function () { this.fillYears(); };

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