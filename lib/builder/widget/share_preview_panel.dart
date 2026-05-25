import 'package:flutter/material.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';

class SharePreviewPanel extends StatelessWidget {
  final InvitationShare share;

  const SharePreviewPanel({super.key, required this.share});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 440,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1.91,
                child:
                    _usesNetworkProvider(share.ogImage)
                        ? Image.network(
                          share.ogImage,
                          fit: BoxFit.cover,
                          errorBuilder: _imageError,
                        )
                        : Image.asset(
                          share.ogImage,
                          fit: BoxFit.cover,
                          errorBuilder: _imageError,
                        ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      share.ogTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      share.ogDescription,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'https://example.com/wedding',
                      style: TextStyle(
                        color: Colors.blue.shade700,
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.blue.shade700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageError(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    return const ColoredBox(
      color: Color(0xFFEFEFEF),
      child: Center(child: Icon(Icons.image_not_supported)),
    );
  }

  bool _usesNetworkProvider(String value) {
    final lower = value.toLowerCase();
    return lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('blob:') ||
        lower.startsWith('data:');
  }
}
