// MOCK DATA
class MockQuizAnswer {
  const MockQuizAnswer({required this.id, required this.letter, required this.text});

  final String id;
  final String letter;
  final String text;
}

// MOCK DATA
class MockFlashcardItem {
  const MockFlashcardItem({required this.question, required this.answer, required this.note});

  final String question;
  final String answer;
  final String note;
}

// MOCK DATA
abstract final class StudyMockData {
  // MOCK DATA
  static const defaultQuizTitle = "Analiza matematyczna – kolokwium 1";
  // MOCK DATA
  static const questionProgressLabel = "Pytanie 12 z 48";
  // MOCK DATA
  static const masteredLabel = "18 opanowanych";
  // MOCK DATA
  static const quizProgress = 0.25;
  // MOCK DATA
  static const questionText = "Która z poniższych funkcji jest ciągła w każdym punkcie zbioru liczb rzeczywistych?";
  // MOCK DATA
  static const correctAnswerId = "b";
  // MOCK DATA
  static const answers = <MockQuizAnswer>[
    MockQuizAnswer(id: "a", letter: "A", text: "f(x) = 1/x"),
    MockQuizAnswer(id: "b", letter: "B", text: "f(x) = |x|"),
    MockQuizAnswer(id: "c", letter: "C", text: "f(x) = ⌊x⌋ (część całkowita)"),
    MockQuizAnswer(id: "d", letter: "D", text: "f(x) = sgn(x)"),
  ];
  // MOCK DATA
  static const correctVerdictSub = "|x| nie ma skoków – w zerze obie granice wynoszą 0 = f(0).";
  // MOCK DATA
  static const wrongVerdictSub = "Poprawna jest odpowiedź B: f(x) = |x|.";
  // MOCK DATA
  static const followUpPromptLabel = "Dlaczego nie ⌊x⌋?";

  // MOCK DATA
  static const aiSubtitle = "Zna treść pytania 12 i Twoją odpowiedź";
  // MOCK DATA
  static const aiContextLabel = "Pytanie 12 · Twoja odpowiedź: C";
  // MOCK DATA
  static const aiUserMessage = "Dlaczego ⌊x⌋ nie jest ciągła?";
  // MOCK DATA
  static const aiReplyParagraphs = <String>[
    "Część całkowita ⌊x⌋ „skacze” w każdej liczbie całkowitej.",
    "Np. przy x → 1⁻ wartości są równe 0, a f(1) = 1. Granica lewostronna różni się od wartości funkcji, więc w x = 1 nie ma ciągłości.",
    "Funkcja |x| nie ma skoków – w zerze obie granice jednostronne wynoszą 0 = f(0).",
  ];
  // MOCK DATA
  static const aiSuggestions = <String>["Podaj podobny przykład", "Wyjaśnij prościej", "A sgn(x)?"];

  // MOCK DATA
  static const defaultFlashcardsTitle = "Fizyka 1 – egzamin";
  // MOCK DATA
  static const flashcardsTotal = 64;
  // MOCK DATA
  static const initialKnownCount = 7;
  // MOCK DATA
  static const initialAgainCount = 2;
  // MOCK DATA
  static const flashcards = <MockFlashcardItem>[
    MockFlashcardItem(
      question: "Co mówi I zasada dynamiki Newtona?",
      answer: "Bez wypadkowej siły ciało nie zmienia prędkości",
      note: "Pozostaje w spoczynku lub porusza się ruchem jednostajnym prostoliniowym.",
    ),
    MockFlashcardItem(
      question: "Jednostka indukcji magnetycznej w układzie SI?",
      answer: "Tesla (T)",
      note: "1 T = 1 kg / (A · s²)",
    ),
    MockFlashcardItem(
      question: "Wzór na energię kinetyczną",
      answer: "Eₖ = ½ · m · v²",
      note: "m – masa, v – prędkość",
    ),
  ];
}
