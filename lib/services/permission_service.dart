import '../data/models/user.dart';

enum UserAction {
  addItem,
  editItem,
  deleteItem,
  addRoom,
  deleteRoom,
  addFloor,
  deleteFloor,
  manageMembers,
  changeRoles,
  calibrateFloors,
  changeSettings,
  clearActivityLog,
  manageShoppingList,
  manageLending,
  manageMoving,
}

class PermissionService {
  static bool can(UserAction action, User? user) {
    if (user == null) return false;
    switch (user.role) {
      case UserRole.admin:
        return true;
      case UserRole.member:
        return [
          UserAction.addItem,
          UserAction.editItem,
          UserAction.deleteItem,
          UserAction.addRoom,
          UserAction.manageShoppingList,
          UserAction.manageLending,
          UserAction.manageMoving,
        ].contains(action);
      case UserRole.viewer:
        return false;
    }
  }
}
