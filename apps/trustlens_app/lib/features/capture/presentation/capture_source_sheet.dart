import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Asks where to take an image from: returns true for the camera, false for the
/// gallery, or null if dismissed.
Future<bool?> showCaptureSourceSheet(BuildContext context) {
  final t = context.trust;
  return showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DsSpacing.lg,
              DsSpacing.xs,
              DsSpacing.lg,
              DsSpacing.sm,
            ),
            child: Text('Add a photo', style: context.texts.titleSmall),
          ),
          ListTile(
            leading: Icon(Icons.photo_camera_outlined, color: t.accent),
            title: const Text('Take a photo'),
            onTap: () => Navigator.of(context).pop(true),
          ),
          ListTile(
            leading: Icon(Icons.photo_library_outlined, color: t.accent),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.of(context).pop(false),
          ),
          const SizedBox(height: DsSpacing.sm),
        ],
      ),
    ),
  );
}
