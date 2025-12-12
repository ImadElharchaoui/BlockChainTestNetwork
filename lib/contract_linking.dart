import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart';
import 'package:web3dart/web3dart.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter/services.dart';

class ContractLinking extends ChangeNotifier {
  // -----------------------
  // RPC / WS URLs
  // -----------------------
  final String _rpcUrl = "http://10.0.2.2:7547"; // Ganache RPC
  final String _wsUrl = "ws://10.0.2.2:7545/";  // Ganache WS

  // Put your Ganache private key here
  final String _privateKey = "0x95a1f841ad38598d96afa7ec8e13f17416f09a61060422ea75a57fe66102d53c";

  // -----------------------
  // Web3 variables
  // -----------------------
  late Web3Client _client;
  bool isLoading = true;

  late String _abiCode;
  late EthereumAddress _contractAddress;
  late Credentials _credentials;
  late DeployedContract _contract;

  late ContractFunction _yourName;
  late ContractFunction _setName;

  late String deployedName = "";

  // -----------------------
  // Constructor
  // -----------------------
  ContractLinking() {
    initialSetup();
  }

  // -----------------------
  // Initialization
  // -----------------------
  Future<void> initialSetup() async {
    // Connect to Ganache via WebSocket (Null-safe version)
    _client = Web3Client(
      _rpcUrl,
      Client(),
      socketConnector: () {
        return WebSocketChannel.connect(Uri.parse(_wsUrl)).cast<String>();
      },
    );

    await getAbi();
    await getCredentials();
    await getDeployedContract();
  }

  // -----------------------
  // Read ABI and contract address
  // -----------------------
  Future<void> getAbi() async {
    String abiString =
        await rootBundle.loadString("src/artifacts/HelloWorld.json");

    final jsonData = jsonDecode(abiString);

    _abiCode = jsonEncode(jsonData["abi"]);

    // 5777 = default Ganache network ID
    _contractAddress =
        EthereumAddress.fromHex(jsonData["networks"]["5777"]["address"]);
  }

  // -----------------------
  // Load credentials from private key
  // -----------------------
  Future<void> getCredentials() async {
    _credentials = EthPrivateKey.fromHex(_privateKey);
  }

  // -----------------------
  // Load Contract from ABI + Address
  // -----------------------
  Future<void> getDeployedContract() async {
    _contract = DeployedContract(
      ContractAbi.fromJson(_abiCode, "HelloWorld"),
      _contractAddress,
    );

    _yourName = _contract.function("yourName");
    _setName = _contract.function("setName");

    await getName();
  }

  // -----------------------
  // Get name from Smart Contract
  // -----------------------
  Future<void> getName() async {
    isLoading = true;
    notifyListeners();

    final result = await _client.call(
      contract: _contract,
      function: _yourName,
      params: [],
    );

    deployedName = result.first;
    isLoading = false;
    notifyListeners();
  }

  // -----------------------
  // Send transaction: setName()
  // -----------------------
  Future<void> setName(String nameToSet) async {
    isLoading = true;
    notifyListeners();

    await _client.sendTransaction(
      _credentials,
      Transaction.callContract(
        contract: _contract,
        function: _setName,
        parameters: [nameToSet],
      ),
      chainId: null, // Ganache does not require it
    );

    await getName();
  }
}
