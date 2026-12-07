import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';
import 'config.dart';
import 'content.dart';
import 'theme.dart';

// ---------- small helpers ----------
Future<void> openUrl(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

void push(BuildContext c, Widget w) =>
    Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

String s(dynamic v) => v == null ? '' : v.toString();

class FormPage extends StatelessWidget {
  final String title;
  final Widget child;
  const FormPage({super.key, required this.title, required this.child});
  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(title)), body: child);
}

// ---------- generic API form ----------
enum Kind { text, phone, number, multiline, date, dropdown }

class F {
  final String key, label;
  final Kind kind;
  final bool required;
  final List<String> options;
  final String? initial;
  const F(this.key, this.label,
      {this.kind = Kind.text,
      this.required = true,
      this.options = const [],
      this.initial});
}

class ApiForm extends StatefulWidget {
  final String? heading;
  final String endpoint, button;
  final List<F> fields;
  const ApiForm(
      {super.key,
      this.heading,
      required this.endpoint,
      required this.button,
      required this.fields});
  @override
  State<ApiForm> createState() => _ApiFormState();
}

class _ApiFormState extends State<ApiForm> {
  final _ctl = <String, TextEditingController>{};
  bool _busy = false, _ok = false;
  String? _msg;

  @override
  void initState() {
    super.initState();
    for (final f in widget.fields) {
      _ctl[f.key] = TextEditingController(text: f.initial ?? '');
    }
  }

  @override
  void dispose() {
    for (final c in _ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(String key) async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: now,
        lastDate: now.add(const Duration(days: 730)));
    if (d != null) {
      setState(() => _ctl[key]!.text = DateFormat('yyyy-MM-dd').format(d));
    }
  }

  Future<void> _submit() async {
    for (final f in widget.fields) {
      if (f.required && _ctl[f.key]!.text.trim().isEmpty) {
        setState(() {
          _ok = false;
          _msg = 'Please fill in: ${f.label}';
        });
        return;
      }
    }
    setState(() {
      _busy = true;
      _msg = null;
    });
    final body = {
      for (final f in widget.fields) f.key: _ctl[f.key]!.text.trim()
    };
    final r = await Api.post(widget.endpoint, body);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _ok = r.success;
      _msg = r.message;
      if (r.success) {
        for (final c in _ctl.values) {
          c.clear();
        }
      }
    });
  }

  Widget _input(F f) {
    final c = _ctl[f.key]!;
    switch (f.kind) {
      case Kind.dropdown:
        return DropdownButtonFormField<String>(
          value: c.text.isEmpty ? null : c.text,
          isExpanded: true,
          decoration: InputDecoration(labelText: f.label),
          items: [
            for (final o in f.options) DropdownMenuItem(value: o, child: Text(o))
          ],
          onChanged: (v) => setState(() => c.text = v ?? ''),
        );
      case Kind.date:
        return TextField(
          controller: c,
          readOnly: true,
          onTap: () => _pickDate(f.key),
          decoration: InputDecoration(
              labelText: f.label, suffixIcon: const Icon(Icons.calendar_today)),
        );
      default:
        final isPhone = f.kind == Kind.phone;
        final isNum = f.kind == Kind.number;
        final isMulti = f.kind == Kind.multiline;
        return TextField(
          controller: c,
          keyboardType: isPhone
              ? TextInputType.phone
              : isNum
                  ? TextInputType.number
                  : isMulti
                      ? TextInputType.multiline
                      : TextInputType.text,
          minLines: isMulti ? 3 : 1,
          maxLines: isMulti ? 5 : 1,
          maxLength: isPhone ? 15 : isNum ? 3 : isMulti ? 2000 : 150,
          inputFormatters: isPhone
              ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]'))]
              : isNum
                  ? [FilteringTextInputFormatter.digitsOnly]
                  : null,
          decoration: InputDecoration(labelText: f.label, counterText: ''),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(20), children: [
      if (widget.heading != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(widget.heading!,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold, color: AppColors.purple)),
        ),
      for (final f in widget.fields)
        Padding(padding: const EdgeInsets.only(bottom: 14), child: _input(f)),
      ElevatedButton(
        onPressed: _busy ? null : _submit,
        child: _busy
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : Text(widget.button),
      ),
      if (_msg != null)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(_msg!,
              style: TextStyle(
                  color: _ok ? Colors.green.shade700 : Colors.red.shade700,
                  fontWeight: FontWeight.w600)),
        ),
    ]);
  }
}

// ---------- the three forms ----------
Widget enquiryForm({String? service, String? item, String? heading}) => ApiForm(
      heading: heading,
      endpoint: 'enquiry.php',
      button: 'Send Enquiry',
      fields: [
        const F('name', 'Your name'),
        const F('phone', 'Phone number', kind: Kind.phone),
        F('service', 'Service needed',
            kind: Kind.dropdown,
            options: serviceOptions,
            initial: serviceOptions.contains(service) ? service : null),
        F('vratham', 'Pooja / Vratham name (optional)',
            required: false, initial: item),
        const F('city', 'City'),
        const F('preferred_date', 'Preferred date (optional)',
            kind: Kind.date, required: false),
      ],
    );

Widget joinForm() => const ApiForm(
      endpoint: 'join_purohit.php',
      button: 'Submit',
      fields: [
        F('full_name', 'Full name'),
        F('city', 'City'),
        F('tradition_languages', 'Tradition & languages (e.g. Smartha, Telugu)'),
        F('phone', 'Phone number', kind: Kind.phone),
        F('experience_years', 'Years of experience', kind: Kind.number),
      ],
    );

Widget providerForm() => const ApiForm(
      endpoint: 'related_services.php',
      button: 'Submit Registration',
      fields: [
        F('full_name', 'Full name'),
        F('business_name', 'Business name (optional)', required: false),
        F('mobile_number', 'Phone number', kind: Kind.phone),
        F('email', 'Email (optional)', required: false),
        F('city', 'City'),
        F('experience_years', 'Years of experience (optional)',
            kind: Kind.number, required: false),
        F('service_category', 'Service category',
            kind: Kind.dropdown, options: relatedCategories),
        F('service_description', 'Briefly describe your services',
            kind: Kind.multiline, required: false),
      ],
    );

// ---------- Home ----------
class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Tile(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold.withOpacity(0.6)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 30, color: AppColors.purple),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text)),
          ]),
        ),
      );
}

void openCategory(BuildContext c, Category cat) =>
    push(c, CategoryScreen(cat));

class HomeScreen extends StatelessWidget {
  final void Function(int) goTab;
  const HomeScreen({super.key, required this.goTab});
  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Image.asset('assets/images/splash.png')),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: ElevatedButton.icon(
              onPressed: () => goTab(2),
              icon: const Icon(Icons.event_note),
              label: const Text('Enquire Now')),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => openUrl('tel:${AppConfig.phone}'),
            icon: const Icon(Icons.call),
            label: const Text('Call Us'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              foregroundColor: AppColors.purple,
              side: const BorderSide(color: AppColors.purple),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 22),
      const Text('Our Services',
          style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.purple)),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        children: [
          for (final cat in categories)
            _Tile(cat.icon, cat.title, () => openCategory(context, cat)),
          _Tile(Icons.miscellaneous_services, 'Related Services',
              () => push(context, const RelatedScreen())),
        ],
      ),
    ]);
  }
}

// ---------- Services ----------
class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget card(IconData icon, String title, VoidCallback onTap) => Card(
          color: Colors.white,
          child: ListTile(
            leading: Icon(icon, color: AppColors.purple),
            title: Text(title,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap,
          ),
        );
    return ListView(padding: const EdgeInsets.all(16), children: [
      for (final cat in categories)
        card(cat.icon, cat.title, () => openCategory(context, cat)),
      card(Icons.miscellaneous_services, 'Related Services',
          () => push(context, const RelatedScreen())),
    ]);
  }
}

class CategoryScreen extends StatelessWidget {
  final Category cat;
  const CategoryScreen(this.cat, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(cat.title)),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text('Tap an item to send an enquiry.'),
          ),
          for (final item in cat.items)
            Card(
              color: Colors.white,
              child: ListTile(
                title: Text(item),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => push(
                    context,
                    FormPage(
                        title: 'Enquire',
                        child: enquiryForm(service: cat.title, item: item))),
              ),
            ),
        ]),
      );
}

// ---------- Related services ----------
class RelatedScreen extends StatefulWidget {
  const RelatedScreen({super.key});
  @override
  State<RelatedScreen> createState() => _RelatedScreenState();
}

class _RelatedScreenState extends State<RelatedScreen> {
  late final Future<List<dynamic>> _f =
      Api.getList('related_services.php', 'providers');
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Related Services')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          ElevatedButton.icon(
            onPressed: () => push(
                context,
                FormPage(
                    title: 'Register as Service Provider',
                    child: providerForm())),
            icon: const Icon(Icons.add_business),
            label: const Text('Register as a service provider'),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<dynamic>>(
            future: _f,
            builder: (c, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()));
              }
              if (snap.hasError) {
                return const Text('Could not load. Please check your internet.');
              }
              final l = snap.data!;
              if (l.isEmpty) return const Text('No service providers listed yet.');
              return Column(children: [
                for (final p in l)
                  Card(
                    color: Colors.white,
                    child: ListTile(
                      title: Text(s(p['business_name']).isNotEmpty
                          ? s(p['business_name'])
                          : s(p['full_name'])),
                      subtitle: Text(
                          '${s(p['service_category'])} • ${s(p['city'])}\n${s(p['service_description'])}'
                              .trim()),
                      isThreeLine: s(p['service_description']).isNotEmpty,
                    ),
                  ),
              ]);
            },
          ),
        ]),
      );
}

// ---------- Purohits ----------
class PurohitsScreen extends StatefulWidget {
  const PurohitsScreen({super.key});
  @override
  State<PurohitsScreen> createState() => _PurohitsScreenState();
}

class _PurohitsScreenState extends State<PurohitsScreen> {
  final _city = TextEditingController();
  late Future<List<dynamic>> _f;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final city = _city.text.trim();
    _f = Api.getList(
        'purohits.php', 'purohits', {if (city.isNotEmpty) 'city': city});
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _city,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => setState(_load),
              decoration: const InputDecoration(
                  hintText: 'Search by city', prefixIcon: Icon(Icons.search)),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
              onPressed: () => setState(_load),
              icon: const Icon(Icons.arrow_forward)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: OutlinedButton.icon(
          onPressed: () =>
              push(context, FormPage(title: 'Join as Purohit', child: joinForm())),
          icon: const Icon(Icons.person_add),
          label: const Text('Join as Purohit'),
          style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              foregroundColor: AppColors.purple),
        ),
      ),
      Expanded(
        child: FutureBuilder<List<dynamic>>(
          future: _f,
          builder: (c, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return const Center(
                  child: Text('Could not load. Please check your internet.'));
            }
            final l = snap.data!;
            if (l.isEmpty) {
              return const Center(child: Text('No purohits found.'));
            }
            return ListView(padding: const EdgeInsets.all(16), children: [
              for (final p in l) _PurohitCard(p as Map),
            ]);
          },
        ),
      ),
    ]);
  }
}

class _PurohitCard extends StatelessWidget {
  final Map p;
  const _PurohitCard(this.p);

  String get _photo {
    final f = s(p['profile_photo']);
    if (f.isEmpty) return '';
    if (f.startsWith('http')) return f;
    if (f.startsWith('assets/')) return 'https://subambhavathu.in/$f';
    return AppConfig.photoBase + f;
  }

  @override
  Widget build(BuildContext context) {
    const ph = ColoredBox(
        color: Color(0xFFEADFF5),
        child: Icon(Icons.person, size: 36, color: AppColors.purple));
    final lines = [
      '${s(p['purohit_id'])} • ${s(p['city'])}',
      '${s(p['experience_years'])} yrs • ${s(p['tradition'])}',
      if (s(p['languages']).isNotEmpty) 'Languages: ${s(p['languages'])}',
      if (s(p['services']).isNotEmpty) 'Services: ${s(p['services'])}',
    ];
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipOval(
            child: SizedBox(
              width: 64,
              height: 64,
              child: _photo.isEmpty
                  ? ph
                  : Image.network(_photo,
                      fit: BoxFit.cover, errorBuilder: (_, __, ___) => ph),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s(p['full_name']),
                  style: const TextStyle(
                      fontSize: 16.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              for (final t in lines)
                Text(t, style: const TextStyle(fontSize: 13, height: 1.35)),
              const SizedBox(height: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: const Size(120, 38)),
                onPressed: () => push(
                    context,
                    FormPage(
                        title: 'Enquire',
                        child: enquiryForm(
                            service: 'Pooja',
                            item:
                                'Purohit: ${s(p['full_name'])} (${s(p['purohit_id'])})'))),
                child: const Text('Enquire'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ---------- More ----------
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget tile(IconData i, String t, VoidCallback f) => Card(
          color: Colors.white,
          child: ListTile(
              leading: Icon(i, color: AppColors.purple),
              title: Text(t),
              trailing: const Icon(Icons.chevron_right),
              onTap: f),
        );
    return ListView(padding: const EdgeInsets.all(16), children: [
      tile(Icons.info_outline, 'About Us',
          () => push(context, const AboutPage())),
      tile(Icons.contact_phone, 'Contact',
          () => push(context, const ContactPage())),
      tile(Icons.person_add, 'Join as Purohit',
          () => push(context, FormPage(title: 'Join as Purohit', child: joinForm()))),
      tile(Icons.add_business, 'Register as service provider',
          () => push(context,
              FormPage(title: 'Register as Service Provider', child: providerForm()))),
    ]);
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('About Us')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset('assets/images/splash.png')),
          const SizedBox(height: 16),
          // TODO: replace with the About Us text from your website
          const Text(
            'Subambhavathu connects families with experienced purohits for '
            'pooja, homam, ceremonies and more.',
            style: TextStyle(fontSize: 16, height: 1.5),
          ),
        ]),
      );
}

class ContactPage extends StatelessWidget {
  const ContactPage({super.key});
  @override
  Widget build(BuildContext context) {
    Widget tile(IconData i, String t, String sub, String url) => Card(
          color: Colors.white,
          child: ListTile(
              leading: Icon(i, color: AppColors.purple),
              title: Text(t),
              subtitle: Text(sub),
              onTap: url.isEmpty ? null : () => openUrl(url)),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Contact')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        tile(Icons.email, 'Email', AppConfig.email, 'mailto:${AppConfig.email}'),
        tile(Icons.call, 'Call', AppConfig.phone, 'tel:${AppConfig.phone}'),
        tile(Icons.chat, 'WhatsApp', 'Chat with us',
            'https://wa.me/${AppConfig.whatsapp}'),
        tile(Icons.location_on, 'Office', AppConfig.address, ''),
      ]),
    );
  }
}
