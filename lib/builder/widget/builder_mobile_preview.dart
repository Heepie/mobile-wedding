import 'package:flutter/material.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/builder/repository/project_preview_repository.dart';
import 'package:mobile_wedding/util/const.dart';
import 'package:mobile_wedding/viewmodel/conversation_viewmodel.dart';
import 'package:mobile_wedding/widget/conversation_widget.dart';
import 'package:mobile_wedding/widget/date_divider.dart';

class BuilderMobilePreview extends StatelessWidget {
  final InvitationProject project;

  const BuilderMobilePreview({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    final viewModel = ConversationViewModel(
      ProjectPreviewRepository(project: project),
    )..showAllImmediately();
    final scrollController = ScrollController();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 390,
          child: ListView(
            controller: scrollController,
            children: [
              _AnnouncementPreview(project: project),
              const DateDivider(),
              ConversationWidget(
                viewModel: viewModel,
                scrollController: scrollController,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementPreview extends StatelessWidget {
  final InvitationProject project;

  const _AnnouncementPreview({required this.project});

  @override
  Widget build(BuildContext context) {
    final announcement = project.announcement;
    return Column(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
          child: _PreviewImage(path: announcement.introImage),
        ),
        const SizedBox(height: 16),
        Text(
          '${announcement.groomName} ${announcement.brideName} 결혼해요!',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          announcement.dateVenue,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 16),
        const TextButton(onPressed: null, child: Text('전체 내용 바로 보기')),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _PreviewImage extends StatelessWidget {
  final String path;

  const _PreviewImage({required this.path});

  @override
  Widget build(BuildContext context) {
    final image =
        _usesNetworkProvider(path)
            ? Image.network(
              path,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: _imageError,
            )
            : Image.asset(
              path,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: _imageError,
            );
    return image;
  }

  bool _usesNetworkProvider(String value) {
    final lower = value.toLowerCase();
    return lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('blob:') ||
        lower.startsWith('data:');
  }

  Widget _imageError(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    return const SizedBox(
      height: 240,
      child: Center(child: Icon(Icons.image_not_supported)),
    );
  }
}
