import '../widgets/kit.dart';

const _faq = [
  (
    'Pul yanglish odamga ketdi. Nima qilay?',
    'Oʻtkazma bir zumda bajariladi va uni ilovadan qaytarib boʻlmaydi. Oluvchi bilan bogʻlaning yoki chek raqami bilan kartani chiqargan bankka murojaat qiling.',
  ),
  (
    'Karta yoʻqoldi yoki raqami birovga maʼlum boʻldi',
    'Kartani oching va "Muzlatish" ni bosing: shu zahoti undan pul yechib boʻlmaydi. Topilsa, kirish kodi bilan qayta faollashtirasiz.',
  ),
  (
    'Limitni qanday oshiraman?',
    'Profil boʻlimida identifikatsiyadan oʻting. Tasdiqlangach limit oʻzi oshadi.',
  ),
  (
    'Barmoq izi yoki yuz ishlamayapti',
    'Avval telefon sozlamalarida barmoq izi yoki yuzni qoʻshing, keyin Profil boʻlimida yoqing. Baʼzi telefonlarda yuz bilan ochish faqat ekran uchun, ilovalarga ruxsat berilmaydi: bunda barmoq izi yoki kod ishlaydi.',
  ),
  (
    'Kirish kodini unutdim',
    'Qulf ekranida "Kodni unutdim" ni bosing. SMS kod bilan qayta kirasiz va yangi kod qoʻyasiz.',
  ),
  (
    'Komissiya qancha?',
    'Karta raqamiga oʻtkazma 0,5%. Telefon raqamiga, oʻz kartalaringiz orasida va xizmatlar uchun toʻlov bepul.',
  ),
];

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Yordam'.tr,
    children: [
      Group(
        inset: 20,
        children: [
          for (final (q, a) in _faq)
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                iconColor: context.c.goldInk,
                collapsedIconColor: context.c.ink2,
                title: Text(
                  q.tr,
                  style: context.t.bodyLarge?.copyWith(fontWeight: FontWeight.w500, height: 1.3),
                ),
                children: [
                  Text(a.tr, style: context.t.bodyMedium?.copyWith(color: context.c.ink2)),
                ],
              ),
            ),
        ],
      ),
    ],
  );
}
