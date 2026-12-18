import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../core/constants/api_config.dart';
import '../core/network/dio_client.dart';
import '../models/blog_item_model.dart';
import '../models/car_loan_content_model.dart';
import '../models/flash_news_item_model.dart';
import '../models/testimonial_item_model.dart';

class CmsViewModel extends ChangeNotifier {
  final DioClient _dioClient = DioClient();

  bool _isTestimonialsLoading = false;
  String? _testimonialsError;
  List<TestimonialItem> _testimonials = [];

  bool _isFlashNewsLoading = false;
  String? _flashNewsError;
  List<FlashNewsItem> _flashNews = [];

  bool get isTestimonialsLoading => _isTestimonialsLoading;
  String? get testimonialsError => _testimonialsError;
  List<TestimonialItem> get testimonials => List.unmodifiable(_testimonials);

  bool get isFlashNewsLoading => _isFlashNewsLoading;
  String? get flashNewsError => _flashNewsError;
  List<FlashNewsItem> get flashNews => List.unmodifiable(_flashNews);

  /// Fetch single blog details from GET /cms/blogs/{id}
  Future<BlogItem?> fetchBlogDetail(String blogId) async {
    final cleanId = blogId.trim();
    if (cleanId.isEmpty) return null;
    final response = await _dioClient.get('${ApiConfig.cmsBlogs}/$cleanId');
    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      if (body is Map) {
        final map = Map<String, dynamic>.from(body);
        final raw = (map['data'] is Map)
            ? Map<String, dynamic>.from(map['data'] as Map)
            : (map['blog'] is Map)
                ? Map<String, dynamic>.from(map['blog'] as Map)
                : map;
        return BlogItem.fromJson(raw);
      }
    }
    return null;
  }

  /// Fetch single testimonial details from GET /cms/testimonials/{id}
  Future<TestimonialItem?> fetchTestimonialDetail(String testimonialId) async {
    final cleanId = testimonialId.trim();
    if (cleanId.isEmpty) return null;
    final response =
        await _dioClient.get('${ApiConfig.cmsTestimonials}/$cleanId');
    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      if (body is Map) {
        final map = Map<String, dynamic>.from(body);
        final raw = (map['data'] is Map)
            ? Map<String, dynamic>.from(map['data'] as Map)
            : (map['testimonial'] is Map)
                ? Map<String, dynamic>.from(map['testimonial'] as Map)
                : map;
        return TestimonialItem.fromJson(raw);
      }
    }
    return null;
  }

  /// Paginated fetch from GET /cms/blogs
  Future<List<BlogItem>> fetchBlogsPage({
    required int pageKey,
    required int pageSize,
    String searchQuery = "",
  }) async {
    final response = await _dioClient.get(
      ApiConfig.cmsBlogs,
      queryParameters: {
        'page': pageKey,
        'per_page': pageSize,
        if (searchQuery.trim().isNotEmpty) 'search': searchQuery.trim(),
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      dynamic rawList;
      if (body is List) {
        rawList = body;
      } else if (body is Map) {
        final blogsNode = body['blogs'];
        final dataNode = body['data'];
        if (blogsNode is Map && blogsNode['data'] is List) {
          rawList = blogsNode['data'];
        } else if (dataNode is Map && dataNode['data'] is List) {
          rawList = dataNode['data'];
        } else if (dataNode is List) {
          rawList = dataNode;
        } else if (blogsNode is List) {
          rawList = blogsNode;
        }
      }

      if (rawList is List) {
        final parsed = rawList
            .whereType<Map>()
            .map((e) => BlogItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (searchQuery.trim().isNotEmpty) {
          final q = searchQuery.trim().toLowerCase();
          return parsed.where((b) {
            return b.title.toLowerCase().contains(q) ||
                b.author.toLowerCase().contains(q) ||
                b.date.toLowerCase().contains(q);
          }).toList();
        }
        return parsed;
      }
    }
    return [];
  }

  /// Fetch testimonials from GET /cms/testimonials
  Future<void> fetchTestimonials() async {
    _isTestimonialsLoading = true;
    _testimonialsError = null;
    notifyListeners();

    try {
      final allItems = <TestimonialItem>[];
      int currentPage = 1;
      int lastPage = 1;

      do {
        final response = await _dioClient.get(
          ApiConfig.cmsTestimonials,
          queryParameters: {
            'page': currentPage,
            'per_page': 100,
          },
        );

        if (response.statusCode == 200 && response.data != null) {
          final body = response.data;
          dynamic rawList;
          if (body is List) {
            rawList = body;
          } else if (body is Map) {
            final tNode = body['testimonials'];
            final dNode = body['data'];
            if (tNode is Map && tNode['data'] is List) {
              rawList = tNode['data'];
              lastPage =
                  int.tryParse(tNode['last_page']?.toString() ?? '1') ?? 1;
            } else if (dNode is Map && dNode['data'] is List) {
              rawList = dNode['data'];
              lastPage =
                  int.tryParse(dNode['last_page']?.toString() ?? '1') ?? 1;
            } else if (dNode is List) {
              rawList = dNode;
            } else if (tNode is List) {
              rawList = tNode;
            }
            final pagination = body['pagination'];
            if (pagination is Map) {
              lastPage =
                  int.tryParse(pagination['last_page']?.toString() ?? '1') ?? 1;
            }
          }

          if (rawList is List) {
            for (final item in rawList) {
              if (item is Map) {
                allItems.add(TestimonialItem.fromJson(
                    Map<String, dynamic>.from(item)));
              }
            }
          }
        }
        currentPage++;
      } while (currentPage <= lastPage);

      _testimonials = allItems;
    } catch (e) {
      _testimonialsError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isTestimonialsLoading = false;
      notifyListeners();
    }
  }

  void addTestimonialLocal(TestimonialItem item) {
    _testimonials.insert(0, item);
    notifyListeners();
  }

  /// Create a new testimonial via POST /cms/testimonials
  Future<bool> createTestimonial({
    required String name,
    String? designation,
    required String feedback,
    required int rating,
    required bool isActive,
    String? photoPath,
  }) {
    return _submitTestimonial(
      endpoint: ApiConfig.cmsTestimonials,
      name: name,
      designation: designation,
      feedback: feedback,
      rating: rating,
      isActive: isActive,
      photoPath: photoPath,
    );
  }

  /// Update an existing testimonial via POST /cms/testimonials/{id}
  Future<bool> updateTestimonial({
    required String id,
    required String name,
    String? designation,
    required String feedback,
    required int rating,
    required bool isActive,
    String? photoPath,
  }) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return Future.value(false);
    return _submitTestimonial(
      endpoint: '${ApiConfig.cmsTestimonials}/$cleanId',
      name: name,
      designation: designation,
      feedback: feedback,
      rating: rating,
      isActive: isActive,
      photoPath: photoPath,
    );
  }

  Future<bool> _submitTestimonial({
    required String endpoint,
    required String name,
    String? designation,
    required String feedback,
    required int rating,
    required bool isActive,
    String? photoPath,
  }) async {
    final fields = <String, dynamic>{
      'full_name': name,
      'name': name,
      if (designation != null && designation.trim().isNotEmpty)
        'designation': designation.trim(),
      'description': feedback,
      'stars': rating,
      'rating': rating,
      'status': isActive ? '1' : '0',
      'visibility': 'public',
    };

    dynamic payload = fields;
    final cleanPhoto = photoPath?.trim() ?? '';
    if (cleanPhoto.isNotEmpty &&
        !cleanPhoto.startsWith('http') &&
        !cleanPhoto.startsWith('assets/') &&
        File(cleanPhoto).existsSync()) {
      final fileName = cleanPhoto.split(Platform.pathSeparator).last;
      payload = FormData.fromMap({
        ...fields,
        'image': await MultipartFile.fromFile(
          cleanPhoto,
          filename: fileName,
          contentType: _imageMediaType(fileName),
        ),
      });
    }

    final response = await _dioClient.post(
      endpoint,
      data: payload,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      await fetchTestimonials();
      return true;
    }
    return false;
  }

  void removeTestimonialLocal(String id) {
    _testimonials.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  /// Delete a testimonial via DELETE /cms/testimonials/{id}
  Future<bool> deleteTestimonial(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;
    final response =
        await _dioClient.delete('${ApiConfig.cmsTestimonials}/$cleanId');
    if (response.statusCode == 200 || response.statusCode == 204) {
      removeTestimonialLocal(cleanId);
      return true;
    }
    return false;
  }

  /// Toggle testimonial status via POST /cms/testimonials/{id}/toggle-status
  Future<bool?> toggleTestimonialStatus(TestimonialItem item) async {
    final cleanId = item.id.trim();
    if (cleanId.isEmpty) return null;

    final targetActive = !item.isActive;
    final response = await _dioClient.post(
      ApiConfig.cmsTestimonialToggleStatus(cleanId),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      bool updatedActive = targetActive;
      final body = response.data;
      if (body is Map) {
        final map = Map<String, dynamic>.from(body);
        final nested = map['data'] is Map
            ? Map<String, dynamic>.from(map['data'] as Map)
            : (map['testimonial'] is Map
                ? Map<String, dynamic>.from(map['testimonial'] as Map)
                : map);
        final raw = nested['is_active'] ??
            nested['status'] ??
            map['is_active'] ??
            map['status'];
        if (raw is bool) {
          updatedActive = raw;
        } else if (raw != null) {
          final s = raw.toString().trim().toLowerCase();
          if (s == '1' || s == 'true' || s == 'active' || s == 'published') {
            updatedActive = true;
          } else if (s == '0' || s == 'false' || s == 'inactive') {
            updatedActive = false;
          }
        }
      }

      for (final t in _testimonials) {
        if (t.id == cleanId) {
          t.isActive = updatedActive;
        }
      }
      notifyListeners();
      return updatedActive;
    }

    throw Exception(
        "Failed to update testimonial status (${response.statusCode})");
  }

  /// Delete a blog via DELETE /cms/blogs/{id}
  Future<bool> deleteBlog(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;
    final response = await _dioClient.delete('${ApiConfig.cmsBlogs}/$cleanId');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  String _blogStatusCode(String? status, bool isActive) {
    final normalized = (status ?? '').trim().toLowerCase();
    if (normalized == 'draft' || normalized == '2') return '2';
    if (normalized == 'inactive' || normalized == '0') return '0';
    if (normalized == 'active' || normalized == '1') return '1';
    return isActive ? '1' : '0';
  }

  String _blogStatusLabelFromRaw(dynamic raw, {required String fallback}) {
    if (raw == null) return fallback;
    if (raw is bool) return raw ? 'Active' : 'Inactive';
    final s = raw.toString().trim().toLowerCase();
    if (s == '2' || s == 'draft') return 'Draft';
    if (s == '0' || s == 'false' || s == 'inactive') return 'Inactive';
    if (s == '1' || s == 'true' || s == 'active' || s == 'published') {
      return 'Active';
    }
    return fallback;
  }

  /// Toggle blog status via POST /cms/blogs/{id}
  /// Returns the updated status label ('Active', 'Draft', or 'Inactive').
  Future<String?> toggleBlogStatus(BlogItem blog) async {
    final cleanId = blog.id.trim();
    if (cleanId.isEmpty) return null;

    final targetStatus = blog.isActive ? 'Inactive' : 'Active';
    final targetCode = targetStatus == 'Active' ? '1' : '0';
    String title = blog.title.trim();
    String author = blog.author.trim();
    String description = (blog.description ?? '').trim();

    if (description.isEmpty || title.isEmpty || author.isEmpty) {
      try {
        final detail = await fetchBlogDetail(cleanId);
        if (detail != null) {
          if (title.isEmpty && detail.title.trim().isNotEmpty) {
            title = detail.title.trim();
          }
          if (author.isEmpty && detail.author.trim().isNotEmpty) {
            author = detail.author.trim();
          }
          if (description.isEmpty &&
              (detail.description ?? '').trim().isNotEmpty) {
            description = detail.description!.trim();
          }
        }
      } catch (_) {}
    }

    final payload = <String, dynamic>{
      if (title.isNotEmpty) 'title': title,
      if (author.isNotEmpty) ...{
        'writer': author,
        'author': author,
        'author_name': author,
      },
      if (description.isNotEmpty) ...{
        'description': description,
        'content': description,
      },
      'status': targetCode,
      'is_active': targetCode == '1' ? 1 : 0,
    };

    final response = await _dioClient.post(
      '${ApiConfig.cmsBlogs}/$cleanId',
      data: payload,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final body = response.data;
      if (body is Map) {
        final map = Map<String, dynamic>.from(body);
        final nested = map['data'] is Map
            ? Map<String, dynamic>.from(map['data'] as Map)
            : (map['blog'] is Map
                ? Map<String, dynamic>.from(map['blog'] as Map)
                : map);
        final raw = nested['status'] ??
            nested['is_active'] ??
            map['status'] ??
            map['is_active'];
        return _blogStatusLabelFromRaw(raw, fallback: targetStatus);
      }
      return targetStatus;
    }

    throw Exception("Failed to update blog status (${response.statusCode})");
  }

  /// Create a new blog via POST /cms/blogs
  Future<bool> createBlog({
    required String title,
    required String author,
    required String description,
    required bool isActive,
    String? status,
    String visibility = 'public',
    String? publishDate,
    String? imagePath,
  }) {
    return _submitBlog(
      endpoint: ApiConfig.cmsBlogs,
      title: title,
      author: author,
      description: description,
      isActive: isActive,
      status: status,
      visibility: visibility,
      publishDate: publishDate,
      imagePath: imagePath,
    );
  }

  /// Update an existing blog via POST /cms/blogs/{id}
  Future<bool> updateBlog({
    required String id,
    required String title,
    required String author,
    required String description,
    required bool isActive,
    String? status,
    String visibility = 'public',
    String? publishDate,
    String? imagePath,
  }) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return Future.value(false);
    return _submitBlog(
      endpoint: '${ApiConfig.cmsBlogs}/$cleanId',
      title: title,
      author: author,
      description: description,
      isActive: isActive,
      status: status,
      visibility: visibility,
      publishDate: publishDate,
      imagePath: imagePath,
    );
  }

  Future<bool> _submitBlog({
    required String endpoint,
    required String title,
    required String author,
    required String description,
    required bool isActive,
    String? status,
    String visibility = 'public',
    String? publishDate,
    String? imagePath,
  }) async {
    final statusCode = _blogStatusCode(status, isActive);
    final fields = <String, dynamic>{
      'title': title,
      'writer': author,
      'author': author,
      'author_name': author,
      'description': description,
      'content': description,
      'status': statusCode,
      'is_active': statusCode == '1' ? 1 : 0,
      'visibility': visibility.toLowerCase(),
      if (publishDate != null && publishDate.trim().isNotEmpty)
        'publish_date': publishDate.trim(),
    };

    dynamic payload = fields;
    final cleanImage = imagePath?.trim() ?? '';
    if (cleanImage.isNotEmpty &&
        !cleanImage.startsWith('http') &&
        !cleanImage.startsWith('assets/') &&
        File(cleanImage).existsSync()) {
      final fileName = cleanImage.split(Platform.pathSeparator).last;
      final mediaType = _imageMediaType(fileName);
      final file = await MultipartFile.fromFile(
        cleanImage,
        filename: fileName,
        contentType: mediaType,
      );
      debugPrint(
          '[CMS_UPLOAD] attaching image=$fileName size=${file.length} type=$mediaType');
      payload = FormData.fromMap({
        ...fields,
        'image': file,
      });
    }

    final response = await _dioClient.post(
      endpoint,
      data: payload,
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  DioMediaType _imageMediaType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'png':
        return DioMediaType('image', 'png');
      case 'webp':
        return DioMediaType('image', 'webp');
      case 'gif':
        return DioMediaType('image', 'gif');
      default:
        return DioMediaType('image', 'jpeg');
    }
  }

  /// Fetch flash news from GET /cms/flash-news
  Future<void> fetchFlashNews() async {
    _isFlashNewsLoading = true;
    _flashNewsError = null;
    notifyListeners();

    try {
      final allItems = <FlashNewsItem>[];
      int currentPage = 1;
      int lastPage = 1;

      do {
        final response = await _dioClient.get(
          ApiConfig.cmsFlashNews,
          queryParameters: {
            'page': currentPage,
            'per_page': 100,
          },
        );

        if (response.statusCode == 200 && response.data != null) {
          final body = response.data;
          dynamic rawList;
          if (body is List) {
            rawList = body;
          } else if (body is Map) {
            final fNode =
                body['flash_news'] ?? body['flashNews'] ?? body['announcements'];
            final dNode = body['data'];
            if (fNode is Map && fNode['data'] is List) {
              rawList = fNode['data'];
              lastPage =
                  int.tryParse(fNode['last_page']?.toString() ?? '1') ?? 1;
            } else if (dNode is Map && dNode['data'] is List) {
              rawList = dNode['data'];
              lastPage =
                  int.tryParse(dNode['last_page']?.toString() ?? '1') ?? 1;
            } else if (dNode is List) {
              rawList = dNode;
            } else if (fNode is List) {
              rawList = fNode;
            }
            final pagination = body['pagination'];
            if (pagination is Map) {
              lastPage =
                  int.tryParse(pagination['last_page']?.toString() ?? '1') ?? 1;
            }
          }

          if (rawList is List) {
            for (final item in rawList) {
              if (item is Map) {
                allItems.add(
                    FlashNewsItem.fromJson(Map<String, dynamic>.from(item)));
              }
            }
          }
        }
        currentPage++;
      } while (currentPage <= lastPage);

      _flashNews = allItems;
    } catch (e) {
      _flashNewsError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isFlashNewsLoading = false;
      notifyListeners();
    }
  }

  void addFlashNewsLocal(FlashNewsItem item) {
    _flashNews.add(item);
    notifyListeners();
  }

  void removeFlashNewsLocal(String id) {
    _flashNews.removeWhere((f) => f.id == id);
    notifyListeners();
  }

  /// Toggle flash news active/inactive status via POST /cms/flash-news/{id}/toggle-status
  Future<bool?> toggleFlashNewsStatus(FlashNewsItem item) async {
    final cleanId = item.id.trim();
    if (cleanId.isEmpty) return null;
    final res =
        await _dioClient.post(ApiConfig.cmsFlashNewsToggleStatus(cleanId));
    if (res.statusCode == 200 || res.statusCode == 201) {
      final body = res.data;
      bool nextActive = !item.isActive;
      if (body is Map && body['status'] != null) {
        final s = body['status'].toString().trim().toLowerCase();
        nextActive = s == '1' || s == 'true' || s == 'active';
      }
      item.isActive = nextActive;
      notifyListeners();
      return nextActive;
    }
    return null;
  }

  /// Delete a flash news item via DELETE /cms/flash-news/{id}
  Future<bool> deleteFlashNews(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;
    final response =
        await _dioClient.delete('${ApiConfig.cmsFlashNews}/$cleanId');
    if (response.statusCode == 200 || response.statusCode == 204) {
      removeFlashNewsLocal(cleanId);
      return true;
    }
    return false;
  }

  /// Create a new flash news item via POST /cms/flash-news
  Future<bool> createFlashNews({
    required String text,
    required String type,
    required int order,
    required bool isActive,
    required String linkTarget,
    String? url,
  }) {
    return _submitFlashNews(
      endpoint: ApiConfig.cmsFlashNews,
      text: text,
      type: type,
      order: order,
      isActive: isActive,
      linkTarget: linkTarget,
      url: url,
    );
  }

  /// Update an existing flash news item via POST /cms/flash-news/{id}
  Future<bool> updateFlashNews({
    required String id,
    required String text,
    required String type,
    required int order,
    required bool isActive,
    required String linkTarget,
    String? url,
  }) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return Future.value(false);
    return _submitFlashNews(
      endpoint: '${ApiConfig.cmsFlashNews}/$cleanId',
      text: text,
      type: type,
      order: order,
      isActive: isActive,
      linkTarget: linkTarget,
      url: url,
    );
  }

  Future<bool> _submitFlashNews({
    required String endpoint,
    required String text,
    required String type,
    required int order,
    required bool isActive,
    required String linkTarget,
    String? url,
  }) async {
    final isNewTab = linkTarget.trim().toLowerCase() == 'new tab' ||
        linkTarget.trim() == '_blank' ||
        linkTarget.trim().toLowerCase() == 'new_tab';
    final payload = <String, dynamic>{
      'title': text.trim(),
      'type': type,
      'order': order,
      'status': isActive ? '1' : '0',
      'link_target': linkTarget,
      'target': isNewTab ? '_blank' : '_self',
      'open_in_new_tab': isNewTab ? 1 : 0,
      if (url != null && url.trim().isNotEmpty) 'url': url.trim(),
    };

    final response = await _dioClient.post(
      endpoint,
      data: payload,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      await fetchFlashNews();
      return true;
    }
    return false;
  }

  /// Paginated fetch from GET /cms/car-loans
  Future<List<CarLoanContentItem>> fetchCarLoansPage({
    required int pageKey,
    required int pageSize,
    String searchQuery = "",
  }) async {
    final response = await _dioClient.get(
      ApiConfig.cmsCarLoans,
      queryParameters: {
        'page': pageKey,
        'per_page': pageSize,
        if (searchQuery.trim().isNotEmpty) 'search': searchQuery.trim(),
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      dynamic rawList;
      if (body is List) {
        rawList = body;
      } else if (body is Map) {
        final lNode =
            body['car_loans'] ?? body['carLoans'] ?? body['loans'];
        final dNode = body['data'];
        if (lNode is Map && lNode['data'] is List) {
          rawList = lNode['data'];
        } else if (dNode is Map && dNode['data'] is List) {
          rawList = dNode['data'];
        } else if (dNode is List) {
          rawList = dNode;
        } else if (lNode is List) {
          rawList = lNode;
        }
      }

      if (rawList is List) {
        final parsed = rawList
            .whereType<Map>()
            .map((e) =>
                CarLoanContentItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (searchQuery.trim().isNotEmpty) {
          final q = searchQuery.trim().toLowerCase();
          return parsed.where((item) {
            return item.title.toLowerCase().contains(q) ||
                item.category.toLowerCase().contains(q) ||
                item.description.toLowerCase().contains(q);
          }).toList();
        }
        return parsed;
      }
    }
    return [];
  }

  /// Delete a car loan item via DELETE /cms/car-loans/{id}
  Future<bool> deleteCarLoan(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;
    final response =
        await _dioClient.delete('${ApiConfig.cmsCarLoans}/$cleanId');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  /// Create a new car loan item via POST /cms/car-loans
  Future<bool> createCarLoan({
    required String title,
    required String category,
    required String description,
    required bool isActive,
    required String visibility,
    required String publishDate,
  }) async {
    final formattedDate = _formatPublishDateForApi(publishDate);
    final response = await _dioClient.post(
      ApiConfig.cmsCarLoans,
      data: {
        'title': title,
        'type': category,
        'description': description,
        'status': isActive ? 1 : 0,
        'is_active': isActive ? 1 : 0,
        'visibility': visibility,
        if (formattedDate != null) 'publish_date': formattedDate,
      },
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  /// Update an existing car loan item via PUT /cms/car-loans/{id}
  Future<bool> updateCarLoan({
    required String id,
    required String title,
    required String category,
    required String description,
    required bool isActive,
    required String visibility,
    required String publishDate,
  }) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;
    final formattedDate = _formatPublishDateForApi(publishDate);
    final response = await _dioClient.put(
      '${ApiConfig.cmsCarLoans}/$cleanId',
      data: {
        'title': title,
        'type': category,
        'description': description,
        'status': isActive ? 1 : 0,
        'is_active': isActive ? 1 : 0,
        'visibility': visibility,
        if (formattedDate != null) 'publish_date': formattedDate,
      },
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  String? _formatPublishDateForApi(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final direct = DateTime.tryParse(trimmed);
    if (direct != null) return direct.toUtc().toIso8601String();

    // Parse UI format like "Dec 17, 2026 @ 10:37"
    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    final match = RegExp(
      r'^([A-Za-z]{3})\s+(\d{1,2}),\s*(\d{4})(?:\s*@\s*(\d{1,2}):(\d{2}))?$',
    ).firstMatch(trimmed);
    if (match != null) {
      final month = months[match.group(1)!.toLowerCase()];
      final day = int.tryParse(match.group(2)!);
      final year = int.tryParse(match.group(3)!);
      final hour = int.tryParse(match.group(4) ?? '0') ?? 0;
      final minute = int.tryParse(match.group(5) ?? '0') ?? 0;
      if (month != null && day != null && year != null) {
        return DateTime(year, month, day, hour, minute)
            .toUtc()
            .toIso8601String();
      }
    }
    return null;
  }

  /// Toggle car loan status via POST /cms/car-loans/{id}/toggle-status
  Future<bool?> toggleCarLoanStatus(CarLoanContentItem item) async {
    final cleanId = item.id.trim();
    if (cleanId.isEmpty) return null;

    final targetActive = !item.isActive;
    final response = await _dioClient.post(
      ApiConfig.cmsCarLoanToggleStatus(cleanId),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      bool updatedActive = targetActive;
      final body = response.data;
      if (body is Map) {
        final map = Map<String, dynamic>.from(body);
        final nested = map['car_loan'] is Map
            ? Map<String, dynamic>.from(map['car_loan'] as Map)
            : (map['data'] is Map
                ? Map<String, dynamic>.from(map['data'] as Map)
                : map);
        final raw = nested['is_active'] ??
            nested['status'] ??
            map['is_active'] ??
            map['status'];
        if (raw is bool) {
          updatedActive = raw;
        } else if (raw != null) {
          final s = raw.toString().trim().toLowerCase();
          if (s == '1' || s == 'true' || s == 'active') {
            updatedActive = true;
          } else if (s == '0' || s == 'false' || s == 'inactive') {
            updatedActive = false;
          }
        }
      }
      return updatedActive;
    }
    return null;
  }
}
