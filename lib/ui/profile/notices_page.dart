import 'package:provider/provider.dart';

import '../../state/app_store.dart';
import '../widgets/kit.dart';
import '../widgets/txn.dart';

class NoticesPage extends StatefulWidget {
  const NoticesPage({super.key});
  @override
  State<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<NoticesPage> {
  @override
  void initState() {
    super.initState();
    final store = context.read<AppStore>();
    WidgetsBinding.instance.addPostFrameCallback((_) => store.run((a) => a.markNoticesRead()));
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AppStore>().data.notices;
    return Screen(
      title: 'Bildirishnomalar'.tr,
      children: [
        if (list.isEmpty)
          Empty(
            icon: Icons.notifications_none_rounded,
            title: 'Yangilik yoʻq'.tr,
            body: 'Toʻlov va oʻtkazmalar haqidagi xabarlar shu yerga keladi.'.tr,
          )
        else
          Group(
            inset: 20,
            children: [
              for (final n in list)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(n.title.tr, style: context.t.titleMedium),
                      const SizedBox(height: 3),
                      Text(n.body.tr, style: context.t.bodyMedium),
                      const SizedBox(height: 6),
                      Text('${dayLabel(n.at)}, ${timeLabel(n.at)}', style: context.t.labelSmall),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
