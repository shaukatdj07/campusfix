import 'package:flutter/material.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../models/complaint_draft.dart';

class DraftCard extends StatelessWidget {
  const DraftCard({
    super.key,
    required this.draft,
    required this.onTap,
    required this.onDelete,
    this.categoryName,
  });

  final ComplaintDraft draft;
  final String? categoryName;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = draft.title.trim().isEmpty ? 'Untitled draft' : draft.title;
    final location = [
      if (draft.building != null) draft.building!,
      if (draft.roomNumber.trim().isNotEmpty) 'Room ${draft.roomNumber.trim()}',
    ].join(', ');
    final photos = draft.imagePaths.length;
    final meta = [
      if (categoryName != null && categoryName!.isNotEmpty) categoryName!,
      if (photos > 0) '$photos ${photos == 1 ? 'photo' : 'photos'}',
      'Saved ${DateFormatter.shortDate(draft.updatedAt)}',
    ].join(' | ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: theme.textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      if (location.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(location,
                            style: theme.textTheme.bodyMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                      const SizedBox(height: 4),
                      Text(meta,
                          style: theme.textTheme.bodyMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Delete draft',
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
