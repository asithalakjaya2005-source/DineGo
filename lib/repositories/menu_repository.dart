import '../models/menu_item_model.dart';
import '../services/menu_service.dart';

class MenuRepository {
  final MenuService _menuService;

  MenuRepository({MenuService? menuService})
    : _menuService = menuService ?? MenuService();

  // Retrieve menu items from the service
  Stream<List<MenuItemModel>> watchMenuItems(String restaurantId) {
    return _menuService.watchMenuItems(restaurantId);
  }
}
