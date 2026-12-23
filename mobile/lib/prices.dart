import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'salons.dart'
    show SalonBox, SalonDetailScreen, SalonHead, SalonPage, salonChip, salonError, salonInk, salonLime, salonMuted, saySalon;
import 'shops.dart';
import 'spot_detail_screen.dart' show openLink;
import 'theme.dart';

TextStyle get _small => TextStyle(fontSize: 13.5, height: 1.45, color: fore(salonMuted));

const _suggest = {
  'food': ['Biryani', 'Meals', 'Parotta', 'Dosa', 'Idli', 'Fish', 'Cake'],
  'grocery': ['Tomato', 'Onion', 'Rice', 'Milk', 'Egg', 'Coconut oil', 'Banana'],
};

/// Each app's own search for the word, so its current price and delivery show there.
const _apps = <String, List<(String, String)>>{
  'food': [
    ('Swiggy', 'https://www.swiggy.com/search?query='),
    ('Zomato', 'https://www.zomato.com/nagercoil'),
  ],
  'grocery': [
    ('Instamart', 'https://www.swiggy.com/instamart/search?query='),
    ('Blinkit', 'https://blinkit.com/s/?q='),
    ('Zepto', 'https://www.zepto.com/search?query='),
    ('BigBasket', 'https://www.bigbasket.com/ps/?q='),
  ],
};

String _link(String base, String words) => base.endsWith('=') ? '$base${Uri.encodeQueryComponent(words)}' : base;

/// One thing, what each shop here charges for it, and where else to look.
class PricesScreen extends StatefulWidget {
  final String group;
  final String words;
  final List<Map<String, dynamic>>? loaded;
  const PricesScreen(this.group, {super.key, this.words = '', this.loaded});
  @override
  State<PricesScreen> createState() => _PricesScreenState();
}

class _PricesScreenState extends State<PricesScreen> {
  late final _search = TextEditingController(text: widget.words);
  late List<Map<String, dynamic>>? _rows = widget.loaded;
  late String _asked = widget.words;
  bool _busy = false;
  int _ask = 0;

  bool get _food => widget.group == 'food';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _find(String text) async {
    final words = text.trim();
    if (words.length < 2) return saySalon(context, tr('Type at least 2 letters.', 'குறைந்தது 2 எழுத்துகள் தட்டச்சு செய்யவும்.'));
    _search.text = words;
    final ask = ++_ask;
    setState(() {
      _asked = words;
      _busy = true;
      _rows = null;
    });
    try {
      final rows = await ApiClient.instance.comparePrices(words, widget.group);
      if (mounted && ask == _ask) setState(() => _rows = rows);
    } catch (e) {
      if (mounted && ask == _ask) saySalon(context, salonError(e));
    }
    if (mounted && ask == _ask) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: _food ? tr('Food prices', 'உணவு விலை') : tr('Grocery prices', 'மளிகை விலை'),
          children: [
            TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: _find,
                decoration: InputDecoration(
                    labelText: _food ? tr('What do you want to eat?', 'என்ன சாப்பிட வேண்டும்?') : tr('What do you want to buy?', 'என்ன வாங்க வேண்டும்?'),
                    suffixIcon: IconButton(
                        tooltip: tr('Search', 'தேடு'), icon: const Icon(Icons.search_rounded), onPressed: () => _find(_search.text)))),
            const SizedBox(height: 10),
            Wrap(spacing: 7, runSpacing: 7, children: [
              for (final w in _suggest[widget.group]!) salonChip(w, _asked == w, () => _find(w)),
            ]),
            const SizedBox(height: 14),
            if (_busy) const Center(child: CircularProgressIndicator()),
            if (_rows != null) ...[
              SalonHead(tr('Shops here, cheapest first', 'உள்ளூர் கடைகள், குறைந்த விலை முதல்')),
              if (_rows!.isEmpty)
                SalonBox(
                    child: Text(tr('No shop here has listed this yet. Ask your shop to add its prices in the app.',
                        'இதை இன்னும் எந்தக் கடையும் பட்டியலிடவில்லை. உங்கள் கடையை விலை சேர்க்கச் சொல்லுங்கள்.'))),
              for (var i = 0; i < _rows!.length; i++)
                SalonBox(
                  color: i == 0 ? const Color(0xFFF0FBD8) : Colors.white,
                  child: InkWell(
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => SalonDetailScreen('${_rows![i]['shop_id']}'))),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${_rows![i]['item']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                          Text('${_rows![i]['shop']} · ${_rows![i]['area']}', style: _small),
                          if (i == 0)
                            Text(tr('Lowest listed price', 'பட்டியலில் குறைந்த விலை'),
                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: fore(salonInk))),
                        ]),
                      ),
                      Text('₹${_rows![i]['price']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                ),
              Text(tr('Check the quantity on each line. Prices are written by the shops and can change.',
                  'ஒவ்வொன்றின் அளவையும் பார்க்கவும். விலைகள் கடைகள் எழுதியவை; மாறலாம்.'), style: _small),
              const SizedBox(height: 14),
            ],
            if (_asked.isNotEmpty) ...[
              SalonHead(tr('Check "$_asked" in delivery apps', '"$_asked" டெலிவரி ஆப்களில் பார்க்க')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (name, base) in _apps[widget.group]!)
                  FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: brand(salonLime), foregroundColor: salonInk),
                      onPressed: () => openLink(_link(base, _asked)),
                      child: Text(name)),
              ]),
              const SizedBox(height: 6),
              Text(tr('Those open the other app or website. Their prices are not copied here, and some may not deliver to your street.',
                  'அவை அந்த ஆப் அல்லது இணையதளத்தைத் திறக்கும். அவற்றின் விலைகள் இங்கு இல்லை; சில உங்கள் பகுதிக்கு வராமலும் இருக்கலாம்.'), style: _small),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => ShopsScreen(kind: _food ? 'food' : 'grocery'))),
                icon: const Icon(Icons.storefront_rounded, size: 18),
                label: Text(_food ? tr('All restaurants', 'அனைத்து உணவகங்கள்') : tr('All supermarkets', 'அனைத்து சூப்பர் மார்க்கெட்'))),
          ],
        ),
      );
}

/// The two ways in, at the top of Food & shops.
class PriceTiles extends StatelessWidget {
  const PriceTiles({super.key});

  Widget _tile(BuildContext context, String group, Color color, IconData icon, String title, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(22),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            leading: Icon(icon, color: Colors.white, size: 30),
            title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
            subtitle: Text(text, style: const TextStyle(color: Color(0xFFFFF3E6))),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PricesScreen(group))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Column(children: [
          _tile(context, 'food', const Color(0xFFB45309), Icons.restaurant_menu_rounded, tr('Order food', 'உணவு ஆர்டர்'),
              tr('Compare prices before you order', 'ஆர்டர் முன் விலை ஒப்பிடுங்கள்')),
          _tile(context, 'grocery', const Color(0xFF15803D), Icons.local_grocery_store_rounded, tr('Groceries', 'மளிகை'),
              tr('Tomato, onion, rice: who sells it cheapest', 'தக்காளி, வெங்காயம், அரிசி: எங்கே குறைவு')),
        ]),
      );
}

const _district = 'https://www.district.in/movies/nagercoil-movie-tickets';

/// Show times change every day, so they are read where the tickets are sold.
class MoviesScreen extends StatelessWidget {
  const MoviesScreen({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: tr('Movies', 'திரைப்படங்கள்'),
          children: [
            SalonBox(
              color: const Color(0xFF9F1239),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('What is showing today?', 'இன்று என்ன படம்?'),
                    style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(tr('Movies, show times, seats and tickets are on the booking sites.', 'படங்கள், காட்சி நேரம், இருக்கை, டிக்கெட் ஆகியவை பதிவுத் தளங்களில் உள்ளன.'),
                    style: const TextStyle(color: Color(0xFFFFE4EA), fontSize: 14, height: 1.45)),
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: brand(salonLime), foregroundColor: salonInk),
                      onPressed: () => openLink(_district),
                      child: Text(tr('Today\'s shows (District)', 'இன்றைய காட்சிகள் (District)'))),
                  OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54)),
                      onPressed: () => openLink('https://in.bookmyshow.com'),
                      child: const Text('BookMyShow')),
                ]),
              ]),
            ),
            SalonHead(tr('Theatres', 'திரையரங்குகள்')),
            OutlinedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopsScreen(kind: 'theatre'))),
                icon: const Icon(Icons.theaters_rounded, size: 18),
                label: Text(tr('Theatre details, address and reviews', 'திரையரங்கு விவரம், முகவரி, கருத்து'))),
            const SizedBox(height: 8),
            Text(tr('Theatre owners can claim their page and list the day\'s films, times and ticket price.',
                'உரிமையாளர்கள் தங்கள் பக்கத்தைப் பெற்று, இன்றைய படங்கள், நேரம், கட்டணத்தைச் சேர்க்கலாம்.'), style: _small),
          ],
        ),
      );
}
