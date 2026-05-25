import 'package:flutter/material.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/builder/repository/project_preview_repository.dart';
import 'package:mobile_wedding/util/const.dart';
import 'package:mobile_wedding/viewmodel/conversation_viewmodel.dart';
import 'package:mobile_wedding/widget/conversation_widget.dart';
import 'package:mobile_wedding/widget/date_divider.dart';

class BuilderMobilePreview extends StatefulWidget {
  final InvitationProject project;
  final bool isPlaying;

  const BuilderMobilePreview({
    super.key,
    required this.project,
    this.isPlaying = false,
  });

  @override
  State<BuilderMobilePreview> createState() => _BuilderMobilePreviewState();
}

class _BuilderMobilePreviewState extends State<BuilderMobilePreview> {
  late final ProjectPreviewRepository _repository;
  late ConversationViewModel _viewModel;
  late ScrollController _scrollController;
  int _playGeneration = 0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _repository = ProjectPreviewRepository(project: widget.project);
    _viewModel = ConversationViewModel(_repository);
    _viewModel.showAllImmediately();
  }

  @override
  void didUpdateWidget(covariant BuilderMobilePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final playChanged = widget.isPlaying != oldWidget.isPlaying;

    if (playChanged) {
      _playGeneration++;
      _repository.project = widget.project;
      _viewModel.dispose();
      _viewModel = ConversationViewModel(_repository);
      if (!widget.isPlaying) {
        _viewModel.showAllImmediately();
      }
      return;
    }

    if (!widget.isPlaying) {
      _repository.project = widget.project;
      _viewModel.showAllImmediately();
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            controller: _scrollController,
            children: [
              _AnnouncementPreview(
                project: widget.project,
                onShowAll: () {
                  _scrollController.animateTo(
                    _scrollController.position.maxScrollExtent,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                  );
                },
              ),
              const DateDivider(),
              ConversationWidget(
                key: ValueKey('conv_$_playGeneration'),
                viewModel: _viewModel,
                scrollController: _scrollController,
                showEnding: widget.project.ending.visible,
                showFooter: widget.project.footer.visible,
                endingMessage: widget.project.ending.message,
                footerText: widget.project.footer.footerText,
                appVersion: widget.project.footer.appVersion,
                profileImage: widget.project.profile.profileImage,
                profileTapImage: widget.project.profile.profileTapImage,
                senderDisplayName: widget.project.meta.senderDisplayName,
                nameCharacters: widget.project.meta.nameCharacters,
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
  final VoidCallback? onShowAll;

  const _AnnouncementPreview({required this.project, this.onShowAll});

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
          announcement.displayTitle,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          announcement.dateVenue,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 16),
        TextButton(onPressed: onShowAll, child: const Text('전체 내용 바로 보기')),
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
