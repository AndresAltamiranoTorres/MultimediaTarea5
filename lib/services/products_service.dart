import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models/models.dart';
import 'package:http/http.dart' as http;

class ProductsService extends ChangeNotifier {
  final String _baseUrl =
      'flutter-practica5-default-rtdb.europe-west1.firebasedatabase.app';
  final List<Product> products = [];
  late Product selectProduct;
  File? newPicture;

  bool isLoading = true;
  bool isSaving = false;

  ProductsService() {
    this.loadProducts();
  }

  Future loadProducts() async {
    isLoading = true;
    notifyListeners();

    final url = Uri.https(_baseUrl, 'products.json');
    final resp = await http.get(url);

    final Map<String, dynamic> productsMap = json.decode(resp.body);

    productsMap.forEach((key, value) {
      final tempProduct = Product.fromMap(value);
      tempProduct.id = key;
      products.add(tempProduct);
    });

    isLoading = false;
    notifyListeners();
  }

  Future saveOrCreateProduct(Product product) async {
    isSaving = true;
    notifyListeners();

    if (product.id == null) {
      //TODO: Crearemos el producto
      await createProduct(product);
    } else {
      //Actualizando producto
      await updateProduct(product);
    }

    isSaving = false;
    notifyListeners();
  }

  Future<String> updateProduct(Product product) async {
    final url = Uri.https(_baseUrl, 'products/${product.id}.json');
    final resp = await http.put(url, body: product.toJson());
    final decodedData = resp.body;
    print(decodedData);

    //Todo: Actualizar la lista local de productes
    final index =
        this.products.indexWhere((element) => element.id == product.id);
    this.products[index] = product;

    return product.id!;
  }

  Future<String> createProduct(Product product) async {
    final url = Uri.https(_baseUrl, 'products.json');
    final resp = await http.post(url, body: product.toJson());
    final decodedData = json.decode(resp.body);
    product.id = decodedData['name'];

    //Todo: Crear producto nuevo
    this.products.add(product);

    return product.id!;
  }

  void updateSelectedImage(String path) {
    this.newPicture = File.fromUri(Uri(path: path));
    this.selectProduct.picture = path;

    notifyListeners();
  }

  Future<String?> uploadImage() async {
    if (newPicture == null) return null;

    // Verificar que el archivo existe
    if (!newPicture!.existsSync()) {
      print('La imagen ya no existe en el dispositivo');
      return null;
    }

    isSaving = true;
    notifyListeners();

    final url = Uri.parse(
      'https://api.cloudinary.com/v1_1/dyjowlpux/image/upload?upload_preset=deberMultimedia',
    );

    final imageUploadRequest = http.MultipartRequest('POST', url);

    try {
      final file = await http.MultipartFile.fromPath(
        'file',
        newPicture!.path,
      );

      imageUploadRequest.files.add(file);

      final streamResponse = await imageUploadRequest.send();

      final resp = await http.Response.fromStream(streamResponse);

      if (resp.statusCode != 200 && resp.statusCode != 201) {
        print('Error al subir imagen');
        print(resp.body);

        isSaving = false;
        notifyListeners();

        return null;
      }

      newPicture = null;

      final decodedData = json.decode(resp.body);

      isSaving = false;
      notifyListeners();

      // Cloudinary devuelve secure_url
      return decodedData['secure_url'];
    } catch (e) {
      print('Error uploadImage: $e');

      isSaving = false;
      notifyListeners();

      return null;
    }
  }
}
