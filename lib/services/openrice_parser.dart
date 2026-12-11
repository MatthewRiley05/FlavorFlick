import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:html/parser.dart' as html;
import 'package:html/dom.dart';

/// Parses the restaurant list from an OpenRice page.
///
/// Supports the current saved-list layout (`/<lang>/user/<id>/saved` and
/// `/<lang>/me/saved`, both desktop and mobile `.poi-list-cell` variants) as
/// well as the legacy desktop bookmark page (`bookmarkrestaurant.htm?userid=...`).
List<BookmarkHtml> parseBookmarks(String rawHtml) {
  final doc = html.parse(rawHtml);

  final cells = doc.querySelectorAll('.poi-list-cell');
  if (cells.isNotEmpty) {
    return cells
        .map(_bookmarkFromListCell)
        .whereType<BookmarkHtml>()
        .toList();
  }

  return doc.querySelectorAll('div.poi').map(_bookmarkFromPoi).toList();
}

String _clean(String? value) =>
    (value ?? '').replaceAll('\u00A0', ' ').trim();

// ---------------------------------------------------------------------------
// Current layout: /<lang>/user/<id>/saved and /<lang>/me/saved
// ---------------------------------------------------------------------------

BookmarkHtml? _bookmarkFromListCell(Element cell) {
  final id = _listCellPoiId(cell);
  final name = _clean(
    (cell.querySelector('.poi-name') ??
            cell.querySelector('.poi-list-cell-title a') ??
            cell.querySelector('.poi-list-cell-title'))
        ?.text,
  );
  if (id == null || name.isEmpty) return null;

  final info =
      cell.querySelector('.poi-list-cell-desktop-right-top-info-section') ??
      cell.querySelector('.poi-list-cell-mobile-right-top-info-section') ??
      cell.querySelector('.poi-list-cell-right-top-info-section');

  // The street address is an unclassed div directly after the title block,
  // or an explicit address element on newer mobile layouts.
  var street = '';
  if (info != null) {
    for (final child in info.children) {
      if (child.localName != 'div') continue;
      final classes = child.classes;
      if (classes.contains('poi-list-cell-title') ||
          classes.contains('poi-list-cell-line-info')) {
        continue;
      }
      final value = _clean(child.text);
      if (value.isNotEmpty) {
        street = value;
        break;
      }
    }
  }
  if (street.isEmpty) {
    street = _clean(
      (cell.querySelector('.poi-list-cell-address') ??
              cell.querySelector('[class*="address"]'))
          ?.text,
    );
  }

  // The line-info row holds the district, cuisine(s) and price range.
  var district = '';
  var price = '';
  final tags = <String>[];

  for (final link in cell.querySelectorAll('.poi-list-cell-line-info-link')) {
    final value = _clean(link.text);
    if (value.isEmpty) continue;

    if (link.querySelector('.location-icon') != null) {
      district = value;
    } else if (_looksLikePrice(value)) {
      price = value;
    } else {
      tags.addAll(
        value.split('/').map(_clean).where((t) => t.isNotEmpty),
      );
    }
  }

  // Fallback for mobile cards where price/tags may sit in plain spans.
  if (price.isEmpty) {
    for (final el in cell.querySelectorAll('.poi-list-cell-line-info span, .poi-list-cell-line-info div')) {
      final value = _clean(el.text);
      if (value.isNotEmpty && _looksLikePrice(value)) {
        price = value;
        break;
      }
    }
  }

  final address = [street, district].where((s) => s.isNotEmpty).join(', ');

  final rating = _listCellRating(cell);

  final lat = double.tryParse(
    cell.attributes['data-lat'] ?? cell.attributes['data-latitude'] ?? '',
  );
  final lng = double.tryParse(
    cell.attributes['data-lng'] ?? cell.attributes['data-longitude'] ?? '',
  );

  return BookmarkHtml(
    id: id,
    name: name,
    address: address,
    tags: tags,
    price: price,
    rating: rating,
    lat: lat,
    lng: lng,
    imageUrl: _listCellImage(cell),
  );
}

bool _looksLikePrice(String value) =>
    value.contains(r'$') ||
    RegExp(r'^(below|above)\s', caseSensitive: false).hasMatch(value);

double _listCellRating(Element cell) {
  const selectors = [
    '.poi-score-row .smile .text',
    '.poi-score-row .smile',
    '.poi-list-cell-score',
    '.poi-score',
    '.score-wrapper',
    '[class*="smile"] .text',
    '[class*="rating"]',
  ];

  for (final sel in selectors) {
    final text = _clean(cell.querySelector(sel)?.text);
    if (text.isEmpty) continue;
    final match = RegExp(r'\d+(?:\.\d+)?').firstMatch(text);
    if (match != null) {
      final parsed = double.tryParse(match.group(0)!);
      if (parsed != null && parsed > 0) return parsed;
    }
  }
  return 0;
}

int? _listCellPoiId(Element cell) {
  final overlayHref = cell
      .querySelector('a.poi-list-cell-desktop-right-link-overlay')
      ?.attributes['href'];
  if (overlayHref != null) {
    final match = RegExp(r'-r(\d+)(?:[/?#]|$)').firstMatch(overlayHref);
    if (match != null) return int.tryParse(match.group(1)!);
  }

  // Mobile cards may not use the desktop overlay link class.
  for (final link in cell.querySelectorAll('a[href]')) {
    final href = link.attributes['href'];
    if (href == null) continue;
    final match = RegExp(r'-r(\d+)(?:[/?#]|$)').firstMatch(href);
    if (match != null) return int.tryParse(match.group(1)!);
  }

  final ga = cell.querySelector('[data-ga-event]')?.attributes['data-ga-event'];
  if (ga != null) {
    final match = RegExp(r'PoiId:(\d+)').firstMatch(ga);
    if (match != null) return int.tryParse(match.group(1)!);
  }

  final dataPoiId =
      cell.attributes['data-poiid'] ?? cell.attributes['data-poi-id'];
  return dataPoiId == null ? null : int.tryParse(dataPoiId);
}

String _listCellImage(Element cell) {
  final img =
      cell.querySelector('.poi-list-cell-media-section-desktop img') ??
      cell.querySelector('.poi-list-cell-media-section img') ??
      cell.querySelector('img');
  final src = img?.attributes['src'] ?? img?.attributes['data-src'] ?? '';
  return src.startsWith('//') ? 'https:$src' : src;
}

// ---------------------------------------------------------------------------
// Legacy layout: bookmarkrestaurant.htm?userid=...
// ---------------------------------------------------------------------------

Element _firstOrEmpty(Element? parent, String sel) =>
    parent?.querySelector(sel) ?? Element.tag('span');

BookmarkHtml _bookmarkFromPoi(Element poi) {
  final info = poi.querySelector('.info')!;

  final street = _firstOrEmpty(
    info,
    '.content > div',
  ).text.replaceAll('\u00A0', ' ').trim();
  final district = _firstOrEmpty(info, '.content a.main_color2').text.trim();

  final address = [street, district].where((s) => s.isNotEmpty).join(', ');

  final tags = info
      .querySelectorAll('.sprite-global-icon4 ~ .content a')
      .map((a) => a.text.trim())
      .toList();

  final price = _firstOrEmpty(
    info,
    '.sprite-global-icon6 ~ .content',
  ).text.trim();

  double rating = 0;
  final ratingDiv = poi.querySelector('.reviewScore > .FL.txt_bold.ML5');

  if (ratingDiv != null) {
    final txt = ratingDiv.text.replaceAll(RegExp(r'[^\d.]'), '').trim();
    rating = double.tryParse(txt) ?? 0;
  }

  String imageUrl = '';
  final imgStyle =
      poi.querySelector('.doorPhoto img')?.attributes['style'] ?? '';

  final match = RegExp(
    r'background-image:\s*url\(([^)]+)\)',
  ).firstMatch(imgStyle);

  if (match != null) {
    imageUrl = match.group(1)!;
    if (imageUrl.startsWith('//')) imageUrl = 'https:$imageUrl';
  }

  return BookmarkHtml(
    id: int.parse(poi.attributes['data-poiid']!),
    name: _firstOrEmpty(poi, '.title a').text.trim(),
    address: address,
    tags: tags,
    price: price,
    rating: rating,
    imageUrl: imageUrl,
  );
}
