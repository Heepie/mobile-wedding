import 'package:mobile_wedding/builder/adapter/project_to_conversation_adapter.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/model/conversation.dart';
import 'package:mobile_wedding/repository/repository.dart';

class ProjectPreviewRepository implements Repository {
  final InvitationProject project;
  final ProjectToConversationAdapter adapter;

  const ProjectPreviewRepository({
    required this.project,
    this.adapter = const ProjectToConversationAdapter(),
  });

  @override
  List<ConversationWithDelay> getConversationsWithDelay() {
    return adapter.build(project);
  }

  @override
  List<Conversation> getAllConversations() {
    return getConversationsWithDelay()
        .map((item) => item.conversation)
        .toList(growable: false);
  }

  @override
  List<String> getImagePathsForCache() {
    return const [];
  }
}
