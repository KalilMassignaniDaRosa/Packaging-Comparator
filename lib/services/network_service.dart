import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkService {
  // Verifica rede ativa
  static Future<bool> isConnected() async {
    final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
    
    // Se o resultado contém 'none', nao ha conexao
    if (connectivityResult.contains(ConnectivityResult.none))
      return false;

    return true;
  }
}