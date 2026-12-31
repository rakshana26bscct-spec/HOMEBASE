import 'home_room.dart';

class HomeTask {
  const HomeTask({
    required this.id,
    required this.title,
    required this.category,
    this.isComplete = false,
  });

  final String id;
  final String title;
  final String category;
  final bool isComplete;

  HomeTask copyWith({bool? isComplete}) => HomeTask(
        id: id,
        title: title,
        category: category,
        isComplete: isComplete ?? this.isComplete,
      );

  Map<String, Object> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'isComplete': isComplete,
      };

  factory HomeTask.fromJson(Map<String, dynamic> json) => HomeTask(
        id: json['id'] as String,
        title: json['title'] as String,
        category: HomeRoom.canonicalize(json['category'] as String),
        isComplete: json['isComplete'] as bool? ?? false,
      );

  static const samples = [
    HomeTask(id: '1', title: 'Water the plants', category: 'Living Rooms'),
    HomeTask(id: '2', title: 'Change the bed sheets', category: 'Bedroom'),
    HomeTask(
      id: '3',
      title: 'Clean the kitchen counters',
      category: 'Kitchen',
      isComplete: true,
    ),
  ];
}
