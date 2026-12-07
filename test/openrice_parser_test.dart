import 'package:flavor_flick/services/openrice_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseBookmarks parses mobile-style .poi-list-cell markup', () {
    const html = '''
    <html><body>
      <div class="poi-list-cell">
        <a href="/en/hongkong/r-sample-noodle-r98765/">
          <div class="poi-list-cell-media-section">
            <img src="//static.openrice.com/sample.jpg" />
          </div>
          <div class="poi-list-cell-mobile-right-top-info-section">
            <div class="poi-list-cell-title">
              <span class="poi-name">Sample Noodle</span>
            </div>
            <div>100 Queen's Road</div>
            <div class="poi-list-cell-line-info">
              <span class="poi-list-cell-line-info-link"><i class="location-icon"></i>Central</span>
              <span class="poi-list-cell-line-info-link">Hong Kong Style / Noodles</span>
              <span class="poi-list-cell-line-info-link">HK\$51-100</span>
            </div>
          </div>
          <div class="poi-score-row"><div class="smile"><span class="text">128</span></div></div>
        </a>
      </div>
    </body></html>
    ''';

    final results = parseBookmarks(html);
    expect(results, hasLength(1));
    final item = results.first;
    expect(item.id, 98765);
    expect(item.name, 'Sample Noodle');
    expect(item.address, "100 Queen's Road, Central");
    expect(item.tags, ['Hong Kong Style', 'Noodles']);
    expect(item.price, r'HK$51-100');
    expect(item.rating, 128);
    expect(item.imageUrl, 'https://static.openrice.com/sample.jpg');
  });

  test('parseBookmarks omits leading comma when street address is empty', () {
    const html = '''
    <html><body>
      <div class="poi-list-cell">
        <a href="/en/hongkong/r-district-only-r11111/">
          <div class="poi-list-cell-mobile-right-top-info-section">
            <div class="poi-list-cell-title">
              <span class="poi-name">District Only Cafe</span>
            </div>
            <div class="poi-list-cell-line-info">
              <span class="poi-list-cell-line-info-link"><i class="location-icon"></i>Causeway Bay</span>
            </div>
          </div>
        </a>
      </div>
    </body></html>
    ''';

    final results = parseBookmarks(html);
    expect(results, hasLength(1));
    expect(results.first.address, 'Causeway Bay');
  });
}
