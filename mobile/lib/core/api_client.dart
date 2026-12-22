import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class SessionUser {
  final String id;
  final String username;
  final String fullName;
  final String locality;
  final List<String> roles;

  const SessionUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.locality,
    required this.roles,
  });

  factory SessionUser.fromJson(Map<String, dynamic> json) => SessionUser(
        id: json['id'] as String,
        username: json['username'] as String,
        fullName: json['full_name'] as String,
        locality: json['locality'] as String,
        roles: List<String>.from(json['roles'] as List),
      );
}

class ProfileCounts {
  final int posts, followers, following, photos;
  const ProfileCounts(this.posts, this.followers, this.following, this.photos);
  factory ProfileCounts.fromJson(Map<String, dynamic> j) => ProfileCounts(
      j['posts'] as int,
      j['followers'] as int,
      j['following'] as int,
      j['photos'] as int);
}

/// A visitor's photo of a tourist spot.
class CommunityPhoto {
  final String id, spotId, name, caption, status, reviewNote;
  const CommunityPhoto(this.id, this.spotId, this.name, this.caption,
      this.status, this.reviewNote);

  factory CommunityPhoto.fromJson(Map<String, dynamic> j) => CommunityPhoto(
        j['id'] as String,
        j['spot_id'] as String,
        j['name'] as String,
        j['caption'] as String? ?? '',
        j['status'] as String,
        j['review_note'] as String? ?? '',
      );

  String url({bool thumb = false}) =>
      '${ApiClient.instance.baseUrl}/spot-photos/$id/image${thumb ? '?size=thumb' : ''}';
}

class ComplaintReceipt {
  final String id;
  final String reference;
  final String status;
  final String acknowledgement;

  const ComplaintReceipt({
    required this.id,
    required this.reference,
    required this.status,
    required this.acknowledgement,
  });

  factory ComplaintReceipt.fromJson(Map<String, dynamic> json) =>
      ComplaintReceipt(
        id: json['id'] as String,
        reference: json['reference'] as String,
        status: json['status'] as String,
        acknowledgement: json['acknowledgement'] as String,
      );
}

class PostSummary {
  final String id;
  final String authorId;
  final String authorName;
  final String username;
  final String badge;
  final String authorLocality;
  final String category;
  final String body;
  final String? location;
  final String? imageUrl;
  final int likes;
  final int comments;
  final String createdAt;
  final String? officialSource;
  final bool likedByViewer;
  final bool savedByViewer;
  final bool authorFollowedByViewer;

  const PostSummary({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.username,
    required this.badge,
    required this.authorLocality,
    required this.category,
    required this.body,
    required this.location,
    required this.imageUrl,
    required this.likes,
    required this.comments,
    required this.createdAt,
    required this.officialSource,
    this.likedByViewer = false,
    this.savedByViewer = false,
    this.authorFollowedByViewer = false,
  });

  factory PostSummary.fromJson(Map<String, dynamic> json) {
    final author = json['author'] as Map<String, dynamic>;
    return PostSummary(
      id: json['id'] as String,
      authorId: author['id'] as String,
      authorName: author['name'] as String,
      username: author['username'] as String,
      badge: author['badge'] as String? ?? 'citizen',
      authorLocality: author['locality'] as String? ?? 'Kanyakumari',
      category: json['category'] as String,
      body: json['body'] as String,
      location: json['location'] as String?,
      imageUrl: ApiClient.absolute(json['image_url'] as String?),
      likes: json['likes'] as int? ?? 0,
      comments: json['comments'] as int? ?? 0,
      createdAt: json['created_at'] as String,
      officialSource: json['official_source'] as String?,
      likedByViewer: json['liked_by_viewer'] as bool? ?? false,
      savedByViewer: json['saved_by_viewer'] as bool? ?? false,
      authorFollowedByViewer:
          json['author_followed_by_viewer'] as bool? ?? false,
    );
  }
}

class CommentSummary {
  final String id, postId, authorId, authorName, username, body, createdAt;
  final String? parentId;
  const CommentSummary({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorName,
    required this.username,
    required this.body,
    required this.createdAt,
    required this.parentId,
  });
  factory CommentSummary.fromJson(Map<String, dynamic> json) {
    final author = json['author'] as Map<String, dynamic>;
    return CommentSummary(
      id: json['id'] as String,
      postId: json['post_id'] as String,
      authorId: author['id'] as String,
      authorName: author['name'] as String,
      username: author['username'] as String,
      body: json['body'] as String,
      createdAt: json['created_at'] as String,
      parentId: json['parent_id'] as String?,
    );
  }
}

class EngagementResult {
  final bool active;
  final int count;
  const EngagementResult(this.active, this.count);
  factory EngagementResult.fromJson(Map<String, dynamic> json) =>
      EngagementResult(json['active'] as bool, json['count'] as int? ?? 0);
}

class CityPin {
  final String id, name, headline, building, town, status;
  final String? link, reviewNote;
  const CityPin({
    required this.id,
    required this.name,
    required this.headline,
    required this.building,
    required this.town,
    required this.status,
    this.link,
    this.reviewNote,
  });
  factory CityPin.fromJson(Map<String, dynamic> json) => CityPin(
        id: json['id'] as String,
        name: json['name'] as String,
        headline: json['headline'] as String,
        building: json['building'] as String,
        town: json['town'] as String,
        status: json['status'] as String,
        link: json['link'] as String?,
        reviewNote: json['review_note'] as String?,
      );
}

class PlaceReviewSummary {
  final String id, authorName, body, createdAt;
  final double rating;
  const PlaceReviewSummary({
    required this.id,
    required this.authorName,
    required this.body,
    required this.createdAt,
    required this.rating,
  });
  factory PlaceReviewSummary.fromJson(Map<String, dynamic> json) {
    final author = json['author'] as Map<String, dynamic>;
    return PlaceReviewSummary(
      id: json['id'] as String,
      authorName: author['name'] as String? ?? 'Neighbour',
      body: json['body'] as String,
      createdAt: json['created_at'] as String,
      rating: (json['rating'] as num).toDouble(),
    );
  }
}

class PlaceSummary {
  final String id;
  final String name;
  final String category;
  final String locality;
  final String summary;
  final double rating;
  final int reviewCount;
  final String priceRange;
  final bool? openNow;
  final double? latitude;
  final double? longitude;
  final String? address;
  final String? phone;
  final String? website;
  final String? hours;
  final String? videoUrl;

  const PlaceSummary({
    required this.id,
    required this.name,
    required this.category,
    required this.locality,
    required this.summary,
    required this.rating,
    required this.reviewCount,
    required this.priceRange,
    required this.openNow,
    this.latitude,
    this.longitude,
    this.address,
    this.phone,
    this.website,
    this.hours,
    this.videoUrl,
  });

  factory PlaceSummary.fromJson(Map<String, dynamic> json) => PlaceSummary(
        id: json['id'] as String,
        name: json['name'] as String,
        category: json['category'] as String,
        locality: json['locality'] as String,
        summary: json['summary'] as String,
        rating: (json['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: json['review_count'] as int? ?? 0,
        priceRange: json['price_range'] as String? ?? '—',
        openNow: json['open_now'] as bool?,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        address: json['address'] as String?,
        phone: json['phone'] as String?,
        website: json['website'] as String?,
        hours: json['hours'] as String?,
        videoUrl: json['video_url'] as String?,
      );
}

class ThreadSummary {
  final String id;
  final String authorName;
  final String username;
  final String body;
  final int replyCount;
  final int repostCount;
  final int likeCount;

  const ThreadSummary({
    required this.id,
    required this.authorName,
    required this.username,
    required this.body,
    required this.replyCount,
    required this.repostCount,
    required this.likeCount,
  });

  factory ThreadSummary.fromJson(Map<String, dynamic> json) {
    final author = json['author'] as Map<String, dynamic>;
    return ThreadSummary(
      id: json['id'] as String,
      authorName: author['name'] as String,
      username: author['username'] as String,
      body: json['body'] as String,
      replyCount: json['reply_count'] as int? ?? 0,
      repostCount: json['repost_count'] as int? ?? 0,
      likeCount: json['like_count'] as int? ?? 0,
    );
  }
}

class JobSummary {
  final String id, title, company, category, locality, pay, description;
  final bool verified;
  const JobSummary(this.id, this.title, this.company, this.category,
      this.locality, this.pay, this.description, this.verified);
  factory JobSummary.fromJson(Map<String, dynamic> json) => JobSummary(
      json['id'] as String,
      json['title'] as String,
      json['company'] as String,
      json['category'] as String,
      json['locality'] as String,
      json['pay'] as String,
      json['description'] as String,
      json['is_verified'] as bool? ?? false);
}

class RentalSummary {
  final String id, title, type, locality, price, details, contactName;
  final bool verified, available;
  const RentalSummary(this.id, this.title, this.type, this.locality, this.price,
      this.details, this.contactName, this.verified, this.available);
  factory RentalSummary.fromJson(Map<String, dynamic> json) => RentalSummary(
      json['id'] as String,
      json['title'] as String,
      json['rental_type'] as String,
      json['locality'] as String,
      json['price'] as String,
      json['details'] as String,
      json['contact_name'] as String,
      json['is_verified'] as bool? ?? false,
      json['is_available'] as bool? ?? false);
}

class EventSummary {
  final String id, title, venue, locality, summary, category, startsAt;
  final bool verified;
  const EventSummary(this.id, this.title, this.venue, this.locality,
      this.summary, this.category, this.startsAt, this.verified);
  factory EventSummary.fromJson(Map<String, dynamic> json) => EventSummary(
      json['id'] as String,
      json['title'] as String,
      json['venue'] as String,
      json['locality'] as String,
      json['summary'] as String,
      json['category'] as String,
      json['starts_at'] as String,
      json['is_verified'] as bool? ?? false);
}

class NewsSummary {
  final String id, category, title, summary, source, locality, publishedAt;
  final bool verified;
  const NewsSummary(this.id, this.category, this.title, this.summary,
      this.source, this.locality, this.publishedAt, this.verified);
  factory NewsSummary.fromJson(Map<String, dynamic> json) => NewsSummary(
      json['id'] as String,
      json['category'] as String,
      json['title'] as String,
      json['summary'] as String,
      json['source'] as String,
      json['locality'] as String,
      json['published_at'] as String,
      json['is_verified'] as bool? ?? false);
}

class FmSummary {
  final String id, name, frequency, description;
  final String? streamUrl;
  final bool live;
  const FmSummary(this.id, this.name, this.frequency, this.description,
      this.streamUrl, this.live);
  factory FmSummary.fromJson(Map<String, dynamic> json) => FmSummary(
      json['id'] as String,
      json['name'] as String,
      json['frequency'] as String,
      json['description'] as String,
      json['stream_url'] as String?,
      json['is_live'] as bool? ?? false);
}

class ProviderSummary {
  final String id, name, category, locality, availability, description;
  final String serviceArea;
  final double rating;
  final int jobsCompleted;
  final int? startingPrice, averageResponseMinutes;
  final bool available, verified;
  const ProviderSummary({
    required this.id,
    required this.name,
    required this.category,
    required this.locality,
    required this.availability,
    required this.description,
    required this.serviceArea,
    required this.rating,
    required this.jobsCompleted,
    required this.startingPrice,
    required this.averageResponseMinutes,
    required this.available,
    required this.verified,
  });
  factory ProviderSummary.fromJson(Map<String, dynamic> json) =>
      ProviderSummary(
        id: json['id'] as String,
        name: json['name'] as String,
        category: json['category'] as String,
        locality: json['locality'] as String,
        availability: json['availability'] as String,
        description: json['description'] as String? ?? '',
        serviceArea: json['service_area'] as String? ?? '',
        rating: (json['rating'] as num?)?.toDouble() ?? 0,
        jobsCompleted: json['jobs_completed'] as int? ?? 0,
        startingPrice: json['starting_price'] as int?,
        averageResponseMinutes: json['average_response_minutes'] as int?,
        available: json['is_available'] as bool? ?? true,
        verified: json['is_verified'] as bool? ?? false,
      );
}

class BookingSummary {
  final String id, providerId, providerName, serviceType, description, locality;
  final String status, createdAt, updatedAt;
  final String? preferredAt;
  final int? quotedPrice;
  const BookingSummary({
    required this.id,
    required this.providerId,
    required this.providerName,
    required this.serviceType,
    required this.description,
    required this.locality,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.preferredAt,
    required this.quotedPrice,
  });
  factory BookingSummary.fromJson(Map<String, dynamic> json) => BookingSummary(
        id: json['id'] as String,
        providerId: json['provider_id'] as String,
        providerName: json['provider_name'] as String,
        serviceType: json['service_type'] as String,
        description: json['description'] as String,
        locality: json['locality'] as String,
        status: json['status'] as String,
        createdAt: json['created_at'] as String,
        updatedAt: json['updated_at'] as String,
        preferredAt: json['preferred_at'] as String?,
        quotedPrice: json['quoted_price'] as int?,
      );
}

class Report {
  final String reference, title, category, description, locality, status;
  final double? latitude, longitude;
  final String? photoUrl;
  const Report(this.reference, this.title, this.category, this.description,
      this.locality, this.status, this.latitude, this.longitude, this.photoUrl);
  factory Report.fromJson(Map<String, dynamic> json) => Report(
      json['reference'] as String,
      json['title'] as String,
      json['category'] as String,
      json['description'] as String,
      json['locality'] as String,
      json['status'] as String,
      (json['latitude'] as num?)?.toDouble(),
      (json['longitude'] as num?)?.toDouble(),
      ApiClient.absolute(json['photo_url'] as String?));
}

class Notice {
  final String title, body, severity, author;
  final DateTime createdAt;
  const Notice(
      this.title, this.body, this.severity, this.author, this.createdAt);
  factory Notice.fromJson(Map<String, dynamic> json) => Notice(
      json['title'] as String,
      json['body'] as String,
      json['severity'] as String,
      json['author_name'] as String,
      DateTime.parse(json['created_at'] as String));
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const _configuredBase = String.fromEnvironment('API_BASE_URL');
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// The signed-in person, or null for a guest. Screens can listen to this.
  final userChanges = ValueNotifier<SessionUser?>(null);
  SessionUser? get currentUser => userChanges.value;
  set currentUser(SessionUser? user) => userChanges.value = user;

  String get baseUrl {
    if (_configuredBase.isNotEmpty) return _configuredBase;
    return kIsWeb
        ? 'http://127.0.0.1:8000/api/v1'
        : 'http://10.0.2.2:8000/api/v1';
  }

  Future<bool> hasSession() async =>
      (await _storage.read(key: 'access_token')) != null;

  Future<List<Report>> getReports({bool mine = false}) async => (mine
          ? await _authorizedList('/complaints/mine')
          : await _getList('/complaints'))
      .map(Report.fromJson)
      .toList();

  /// Photos come back as a path on the API server.
  static String? absolute(String? url) => url != null && url.startsWith('/')
      ? Uri.parse(instance.baseUrl).resolve(url).toString()
      : url;

  Future<Set<String>> readSavedPlaces() async => {
        for (final id in jsonDecode(
            await _storage.read(key: 'saved_places') ?? '[]') as List<dynamic>)
          id as String
      };

  Future<void> writeSavedPlaces(Set<String> ids) =>
      _storage.write(key: 'saved_places', value: jsonEncode(ids.toList()));

  Future<List<Notice>> getNotices() async =>
      (await _getList('/announcements')).map(Notice.fromJson).toList();

  Future<DateTime?> noticesSeenAt() async =>
      DateTime.tryParse(await _storage.read(key: 'notices_seen') ?? '');

  Future<void> markNoticesSeen(DateTime at) =>
      _storage.write(key: 'notices_seen', value: at.toUtc().toIso8601String());

  Future<bool> restoreSession() async {
    if (!await hasSession()) return false;
    try {
      currentUser = await me();
      return true;
    } on ApiException catch (error) {
      // A sleeping server is not a reason to sign someone out.
      if (error.statusCode == 401) await logout();
      return false;
    }
  }

  Future<SessionUser> login(String username, String password) async {
    final data = await _request(
      'POST',
      '/auth/login',
      body: {'username': username.trim(), 'password': password},
    );
    await _saveTokens(data);
    currentUser = SessionUser.fromJson(data['user'] as Map<String, dynamic>);
    return currentUser!;
  }

  Future<SessionUser> register({
    required String username,
    required String fullName,
    required String password,
    required String locality,
  }) async {
    final data = await _request('POST', '/auth/register', body: {
      'username': username.trim(),
      'full_name': fullName.trim(),
      'password': password,
      'locality': locality.trim(),
    });
    await _saveTokens(data);
    currentUser = SessionUser.fromJson(data['user'] as Map<String, dynamic>);
    return currentUser!;
  }

  Future<SessionUser> me() async {
    final data = await _authorized('GET', '/users/me');
    currentUser = SessionUser.fromJson(data);
    return currentUser!;
  }

  Future<ProfileCounts> getProfile() async =>
      ProfileCounts.fromJson(await _authorized('GET', '/users/me/profile'));

  Future<List<PostSummary>> getMyPosts({bool saved = false}) async =>
      (await _authorizedList('/users/me/posts?saved=$saved'))
          .map(PostSummary.fromJson)
          .toList();

  Future<void> updateProfile(String fullName, String locality) async {
    currentUser = SessionUser.fromJson(await _authorized('PATCH', '/users/me',
        body: {'full_name': fullName.trim(), 'locality': locality.trim()}));
  }

  Future<ComplaintReceipt> createComplaint({
    required String title,
    required String category,
    required String description,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    final data = await _authorized('POST', '/complaints', body: {
      'title': title,
      'category': category,
      'description': description,
      'locality': locality,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'urgency': 'normal',
    });
    return ComplaintReceipt.fromJson(data);
  }

  Future<Map<String, dynamic>> createPost({
    required String body,
    required String category,
    String? location,
  }) =>
      _authorized('POST', '/posts', body: {
        'body': body.trim(),
        'category': category,
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
      });

  Future<Map<String, dynamic>> submitPlace({
    required String name,
    required String category,
    required String locality,
    required String summary,
    required double latitude,
    required double longitude,
    String? phone,
    String? hours,
    String? website,
    String? videoUrl,
  }) =>
      _authorized('POST', '/places/submissions', body: {
        'name': name.trim(),
        'category': category,
        'locality': locality.trim(),
        'summary': summary.trim(),
        'latitude': latitude,
        'longitude': longitude,
        if (phone != null) 'phone': phone,
        if (hours != null) 'hours': hours,
        if (website != null) 'website': website,
        if (videoUrl != null) 'video_url': videoUrl,
      });

  /// Whether this account can approve photos.
  bool get canModerate =>
      currentUser?.roles.contains('platform_admin') ?? false;

  Future<List<CommunityPhoto>> getSpotPhotos({String? spotId}) async =>
      (await _getList(
              '/spot-photos${spotId == null ? '' : '?spot_id=$spotId'}'))
          .map(CommunityPhoto.fromJson)
          .toList();

  Future<List<CommunityPhoto>> getMySpotPhotos() async =>
      (await _authorizedList('/spot-photos/mine'))
          .map(CommunityPhoto.fromJson)
          .toList();

  Future<List<CommunityPhoto>> getPendingSpotPhotos() async =>
      (await _authorizedList('/admin/spot-photos/pending'))
          .map(CommunityPhoto.fromJson)
          .toList();

  Future<void> deleteSpotPhoto(String id) async {
    await _authorized('DELETE', '/spot-photos/$id');
  }

  Future<void> decideSpotPhoto(String id, bool approve, [String? note]) async {
    await _authorized('POST', '/admin/spot-photos/$id/decision',
        body: {'approve': approve, 'review_note': note});
  }

  /// Unapproved photos are only readable with a moderator's token.
  Future<Uint8List> getReviewImage(String id) async {
    // Any signed-in call refreshes an expired token first.
    await me();
    final token = await _storage.read(key: 'access_token');
    final r = await http.get(Uri.parse('$baseUrl/admin/spot-photos/$id/image'),
        headers: {'Authorization': 'Bearer $token'});
    if (r.statusCode != 200) {
      throw ApiException('Could not load this photo.',
          statusCode: r.statusCode);
    }
    return r.bodyBytes;
  }

  Future<CommunityPhoto> uploadSpotPhoto({
    required String spotId,
    required String caption,
    required Uint8List bytes,
  }) async {
    await me();
    final token = await _storage.read(key: 'access_token');
    final request =
        http.MultipartRequest('POST', Uri.parse('$baseUrl/spot-photos'))
          ..headers['Authorization'] = 'Bearer $token'
          ..fields.addAll(
              {'spot_id': spotId, 'caption': caption, 'own_photo': 'true'})
          ..files.add(http.MultipartFile.fromBytes('photo', bytes,
              filename: 'photo.jpg'));
    http.Response r;
    try {
      r = await http.Response.fromStream(
          await request.send().timeout(const Duration(seconds: 90)));
    } catch (_) {
      throw const ApiException(
          'The photo did not upload. Check your connection and try again.');
    }
    Object? data;
    try {
      data = jsonDecode(r.body);
    } catch (_) {}
    if (r.statusCode != 201 || data is! Map<String, dynamic>) {
      final detail = data is Map ? data['detail'] : null;
      throw ApiException(
          detail is Map
              ? '${detail['message']}'
              : 'The photo did not upload. Try again.',
          statusCode: r.statusCode);
    }
    return CommunityPhoto.fromJson(data);
  }

  Future<CityPin?> getMyCityPin() async {
    final data = await _authorized('GET', '/city/people/mine');
    return data.isEmpty ? null : CityPin.fromJson(data);
  }

  Future<CityPin> saveMyCityPin({
    required String headline,
    required String building,
    required String town,
    String? link,
  }) async {
    final data = await _authorized('PUT', '/city/people/mine', body: {
      'headline': headline.trim(),
      'building': building.trim(),
      'town': town,
      'link': (link == null || link.trim().isEmpty) ? null : link.trim(),
    });
    return CityPin.fromJson(data);
  }

  Future<void> deleteMyCityPin() async {
    await _authorized('DELETE', '/city/people/mine');
  }

  Future<List<PlaceReviewSummary>> getPlaceReviews(String placeId) async =>
      (await _getList('/places/$placeId/reviews'))
          .map(PlaceReviewSummary.fromJson)
          .toList();

  Future<PlaceReviewSummary> addPlaceReview(
      String placeId, double rating, String body) async {
    final data = await _authorized('POST', '/places/$placeId/reviews',
        body: {'rating': rating, 'body': body.trim()});
    return PlaceReviewSummary.fromJson(data);
  }

  Future<List<PostSummary>> getFeed({String tab = 'for_you'}) async {
    final path = '/feed?tab=${Uri.encodeQueryComponent(tab)}';
    final items = await hasSession()
        ? await _authorizedList(path)
        : await _getList(path);
    return items.map(PostSummary.fromJson).toList();
  }

  Future<List<CommentSummary>> getComments(String postId) async =>
      (await _getList('/posts/$postId/comments'))
          .map(CommentSummary.fromJson)
          .toList();

  Future<CommentSummary> addComment(String postId, String body,
      {String? parentId}) async {
    final data = await _authorized('POST', '/posts/$postId/comments', body: {
      'body': body.trim(),
      if (parentId != null) 'parent_id': parentId,
    });
    return CommentSummary.fromJson(data);
  }

  Future<EngagementResult> toggleLike(String postId) async =>
      EngagementResult.fromJson(
          await _authorized('POST', '/posts/$postId/like'));

  Future<EngagementResult> toggleSave(String postId) async =>
      EngagementResult.fromJson(
          await _authorized('POST', '/posts/$postId/save'));

  Future<bool> toggleFollow(String userId) async {
    final data = await _authorized('POST', '/users/$userId/follow');
    return data['following'] as bool;
  }

  Future<List<PlaceSummary>> getPlaces() async {
    final uri = Uri.parse('$baseUrl/places');
    try {
      final response = await http.get(uri);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException('Could not load places.',
            statusCode: response.statusCode);
      }
      final items = jsonDecode(response.body) as List<dynamic>;
      return items
          .map((item) => PlaceSummary.fromJson(item as Map<String, dynamic>))
          .toList();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
          'Cannot reach Namma Kumari. Showing saved places.');
    }
  }

  Future<List<ThreadSummary>> getThreads() async {
    final items = await _getList('/threads');
    return items.map(ThreadSummary.fromJson).toList();
  }

  Future<ThreadSummary> createThread(String body) async {
    final data = await _authorized('POST', '/threads', body: {
      'body': body.trim(),
    });
    return ThreadSummary.fromJson(data);
  }

  Future<List<JobSummary>> getWork() async =>
      (await _getList('/work')).map(JobSummary.fromJson).toList();

  Future<List<RentalSummary>> getRentals() async =>
      (await _getList('/rentals')).map(RentalSummary.fromJson).toList();

  Future<List<EventSummary>> getEvents() async =>
      (await _getList('/events')).map(EventSummary.fromJson).toList();

  Future<List<NewsSummary>> getNews() async =>
      (await _getList('/news')).map(NewsSummary.fromJson).toList();

  Future<List<FmSummary>> getFmStations() async =>
      (await _getList('/fm/stations')).map(FmSummary.fromJson).toList();

  Future<List<ProviderSummary>> getProviders(
      {String? category, String? locality}) async {
    final query = <String, String>{
      if (category != null && category.isNotEmpty) 'category': category,
      if (locality != null && locality.isNotEmpty) 'locality': locality,
    };
    final suffix = query.isEmpty ? '' : '?${Uri(queryParameters: query).query}';
    return (await _getList('/services/providers$suffix'))
        .map(ProviderSummary.fromJson)
        .toList();
  }

  Future<BookingSummary> createBooking({
    required String providerId,
    required String serviceType,
    required String description,
    required String locality,
    String? preferredAt,
  }) async =>
      BookingSummary.fromJson(await _authorized('POST', '/bookings', body: {
        'provider_id': providerId,
        'service_type': serviceType,
        'description': description.trim(),
        'locality': locality.trim(),
        if (preferredAt != null) 'preferred_at': preferredAt,
      }));

  Future<List<BookingSummary>> getBookings() async {
    final data = await _authorizedList('/bookings');
    return data.map(BookingSummary.fromJson).toList();
  }

  Future<BookingSummary> cancelBooking(String bookingId) async =>
      BookingSummary.fromJson(await _authorized('PATCH', '/bookings/$bookingId',
          body: {'status': 'cancelled'}));

  Future<void> logout() async {
    currentUser = null;
    await _storage.deleteAll();
  }

  Future<Map<String, dynamic>> _authorized(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    var token = await _storage.read(key: 'access_token');
    if (token == null) throw const ApiException('Please sign in to continue.');
    try {
      return await _request(method, path, body: body, token: token);
    } on ApiException catch (error) {
      if (error.statusCode != 401) rethrow;
      token = await _refresh();
      return _request(method, path, body: body, token: token);
    }
  }

  Future<List<Map<String, dynamic>>> _getList(String path) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl$path'));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException('Could not load content.',
            statusCode: response.statusCode);
      }
      final items = jsonDecode(response.body) as List<dynamic>;
      return items.cast<Map<String, dynamic>>();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Cannot reach Namma Kumari right now.');
    }
  }

  Future<List<Map<String, dynamic>>> _authorizedList(String path) async {
    var token = await _storage.read(key: 'access_token');
    if (token == null) throw const ApiException('Please sign in to continue.');
    try {
      final response = await http.get(Uri.parse('$baseUrl$path'), headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });
      if (response.statusCode == 401) {
        token = await _refresh();
        return await _authorizedList(path);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final decoded =
            response.body.isEmpty ? null : jsonDecode(response.body);
        final detail =
            decoded is Map<String, dynamic> ? decoded['detail'] : null;
        final message = detail is Map<String, dynamic>
            ? detail['message'] as String?
            : detail is String
                ? detail
                : null;
        throw ApiException(message ?? 'Could not load your bookings.',
            statusCode: response.statusCode);
      }
      return (jsonDecode(response.body) as List<dynamic>)
          .cast<Map<String, dynamic>>();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Cannot reach Namma Kumari right now.');
    }
  }

  Future<String> _refresh() async {
    final refreshToken = await _storage.read(key: 'refresh_token');
    if (refreshToken == null) {
      throw const ApiException(
          'Your session has expired. Please sign in again.');
    }
    try {
      final data = await _request('POST', '/auth/refresh',
          body: {'refresh_token': refreshToken});
      await _saveTokens(data);
      return data['access_token'] as String;
    } on ApiException {
      await logout();
      rethrow;
    }
  }

  Future<void> _saveTokens(Map<String, dynamic> data) async {
    await Future.wait([
      _storage.write(
          key: 'access_token', value: data['access_token'] as String),
      _storage.write(
          key: 'refresh_token', value: data['refresh_token'] as String),
    ]);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    late http.Response response;
    final uri = Uri.parse('$baseUrl$path');
    try {
      response = switch (method) {
        'POST' =>
          await http.post(uri, headers: headers, body: jsonEncode(body ?? {})),
        'PATCH' =>
          await http.patch(uri, headers: headers, body: jsonEncode(body ?? {})),
        'PUT' =>
          await http.put(uri, headers: headers, body: jsonEncode(body ?? {})),
        'DELETE' => await http.delete(uri, headers: headers),
        _ => await http.get(uri, headers: headers),
      };
    } catch (_) {
      throw const ApiException(
          'Cannot reach Namma Kumari. Check that the API is running.');
    }
    final raw = response.body.isEmpty ? null : jsonDecode(response.body);
    final decoded = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decoded['detail'];
      final message = detail is Map<String, dynamic>
          ? detail['message'] as String?
          : detail is String
              ? detail
              : null;
      throw ApiException(message ?? 'Something went wrong.',
          statusCode: response.statusCode);
    }
    return decoded;
  }
}
