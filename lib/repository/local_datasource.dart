import 'package:mobile_wedding/model/conversation.dart';
import 'package:mobile_wedding/repository/local_datasource.generated.dart';

/// Local data source providing wedding conversation data.
///
/// The editable conversation flow is generated into
/// [local_datasource.generated.dart] so builder exports can replace the flow
/// without overwriting this stable wrapper.
class LocalDataSource {
  LocalDataSource._privateConstructor();

  static final LocalDataSource _instance =
      LocalDataSource._privateConstructor();

  factory LocalDataSource() => _instance;

  final List<ConversationWithDelay> _mainConversation =
      buildGeneratedConversation();

  /// Returns list of conversations with delay information.
  List<ConversationWithDelay> getConversationList() => _mainConversation;

  /// Returns list of image paths for preloading.
  List<String> getImagePathsForCache() {
    return getGeneratedImagePathsForCache();
  }
}
