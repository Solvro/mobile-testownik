import "package:path/path.dart";
import "package:path_provider/path_provider.dart";

import "../../objectbox.g.dart";
import "entities/answer_entity.dart";
import "entities/folder_entity.dart";
import "entities/question_entity.dart";
import "entities/quiz_entity.dart";

class ObjectBoxStore {
  final Store store;

  ObjectBoxStore._create(this.store);

  static Future<ObjectBoxStore> create({String? customDirectory}) async {
    final String dirPath;
    if (customDirectory != null) {
      dirPath = customDirectory;
    } else {
      final docsDir = await getApplicationDocumentsDirectory();
      dirPath = join(docsDir.path, "testownik_obx");
    }
    final store = await openStore(directory: dirPath);
    return ObjectBoxStore._create(store);
  }

  Box<FolderEntity> get folders => store.box<FolderEntity>();
  Box<QuizEntity> get quizzes => store.box<QuizEntity>();
  Box<QuestionEntity> get questions => store.box<QuestionEntity>();
  Box<AnswerEntity> get answers => store.box<AnswerEntity>();
  void close() => store.close();
}
