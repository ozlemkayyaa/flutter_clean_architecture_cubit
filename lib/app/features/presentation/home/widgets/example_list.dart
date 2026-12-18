import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/widgets/empty_state/app_empty_state.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/app/features/presentation/home/widgets/example_list_tile.dart';
import 'package:material_ui/material_ui.dart';

class ExampleList extends StatelessWidget {
  const ExampleList({
    super.key,
    required this.examples,
    required this.onDelete,
  });

  final List<ExampleModel> examples;
  final Future<bool> Function(ExampleModel example) onDelete;

  @override
  Widget build(BuildContext context) {
    if (examples.isEmpty) {
      return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: AppEmptyState(
              icon: Assets.icons.inbox,
              title: context.l10n.examplesEmpty,
            ),
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: examples.length,
      itemBuilder: (context, index) {
        final example = examples[index];
        return ExampleListTile(
          key: ValueKey('example_${example.id}'),
          example: example,
          onDelete: () => onDelete(example),
        );
      },
    );
  }
}
