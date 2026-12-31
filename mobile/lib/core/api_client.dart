import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart' show Sha256;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../city_prefs.dart' show tamilOn;
import '../platform/web_tools.dart';
import '../vault_crypto.dart';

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
  final String phone;
  final bool takesApplications;
  const JobSummary(this.id, this.title, this.company, this.category,
      this.locality, this.pay, this.description, this.verified,
      [this.phone = '', this.takesApplications = false]);
  factory JobSummary.fromJson(Map<String, dynamic> json) => JobSummary(
      json['id'] as String,
      json['title'] as String,
      json['company'] as String,
      json['category'] as String,
      json['locality'] as String,
      json['pay'] as String,
      json['description'] as String,
      json['is_verified'] as bool? ?? false,
      json['phone'] as String? ?? '',
      json['takes_applications'] as bool? ?? false);
}

class RentalSummary {
  final String id, title, type, locality, price, details, contactName;
  final bool verified, available;
  final String phone;
  const RentalSummary(this.id, this.title, this.type, this.locality, this.price,
      this.details, this.contactName, this.verified, this.available,
      [this.phone = '']);
  factory RentalSummary.fromJson(Map<String, dynamic> json) => RentalSummary(
      json['id'] as String,
      json['title'] as String,
      json['rental_type'] as String,
      json['locality'] as String,
      json['price'] as String,
      json['details'] as String,
      json['contact_name'] as String,
      json['is_verified'] as bool? ?? false,
      json['is_available'] as bool? ?? false,
      json['phone'] as String? ?? '');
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
  final String customerId, customerName;
  final String? workerUserId;
  final String? preferredAt;
  final int? quotedPrice;
  const BookingSummary({
    this.customerId = '',
    this.customerName = '',
    this.workerUserId,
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
        customerId: json['customer_id'] as String? ?? '',
        customerName: json['customer_name'] as String? ?? '',
        workerUserId: json['worker_user_id'] as String?,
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

class VaultData {
  final VaultKeyData? key;
  final List<({String id, String meta})> documents;
  const VaultData(this.key, this.documents);
  factory VaultData.fromJson(Map<String, dynamic> j) => VaultData(
      j['key'] == null
          ? null
          : VaultKeyData.fromJson(j['key'] as Map<String, dynamic>),
      [
        for (final d in j['documents'] as List)
          (id: d['id'] as String, meta: d['meta'] as String)
      ]);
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
  /// My own approved picture. Null when I have none or nobody is signed in.
  final myPhoto = ValueNotifier<String?>(null);
  String _photoOf = '';

  Future<void> loadMyPhoto() async {
    final id = currentUser?.id ?? '';
    if (id == _photoOf) return;
    _photoOf = id;
    myPhoto.value = null;
    if (id.isEmpty) return;
    try {
      final url = absolute((await _authorized('GET', '/users/$id/profile'))['avatar_url'] as String?);
      if (_photoOf == id) myPhoto.value = url;
    } catch (_) {
      if (_photoOf == id) _photoOf = '';
    }
  }

  SessionUser? get currentUser => userChanges.value;
  set currentUser(SessionUser? user) => userChanges.value = user;

  String get baseUrl {
    if (_configuredBase.isNotEmpty) return _configuredBase;
    return kIsWeb
        ? 'http://127.0.0.1:8000/api/v1'
        : 'http://10.0.2.2:8000/api/v1';
  }

  /// A saved value, or null. One that can no longer be read is thrown away.
  Future<String?> _kept(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      try {
        await _storage.delete(key: key);
      } catch (_) {
        // Nothing more to do: it counts as not saved.
      }
      return null;
    }
  }

  /// Makes the browser's storage key before anything else is saved.
  Future<void> prepareStorage() async {
    try {
      if (await _kept('ready') == null) await _storage.write(key: 'ready', value: '1');
    } catch (_) {
      // Private windows may refuse storage. The app still opens.
    }
  }

  Future<bool> hasSession() async =>
      (await _kept('access_token')) != null;

  // City problems ----------------------------------------------------------
  Future<List<Map<String, dynamic>>> getProblems({bool mine = false}) async =>
      mine || await hasSessionSafe()
          ? _authorizedList(mine ? '/problems/mine' : '/problems')
          : _getList('/problems');

  Future<Map<String, dynamic>> getProblem(String id) async =>
      await hasSessionSafe()
          ? _authorized('GET', '/problems/$id')
          : _request('GET', '/problems/$id');

  Future<Map<String, dynamic>> supportProblem(String id, bool on) =>
      _authorized(on ? 'POST' : 'DELETE', '/problems/$id/support');

  Future<Map<String, dynamic>> markProblemFixed(String id, bool fixed) =>
      _authorized('POST', '/problems/$id/fixed', body: {'fixed': fixed});

  Future<Map<String, dynamic>> commentOnProblem(String id, String body) =>
      _authorized('POST', '/problems/$id/comments', body: {'body': body});

  Future<Map<String, dynamic>> deleteProblemComment(String id, String comment) =>
      _authorized('DELETE', '/problems/$id/comments/$comment');

  Future<void> deleteProblem(String id) => _authorized('DELETE', '/problems/$id');

  Future<void> flagProblem(String kind, String id, String reason) =>
      _authorized('POST', '/problem-flags/$kind/$id', body: {'reason': reason});

  Future<List<Map<String, dynamic>>> getProblemFlags() =>
      _authorizedList('/admin/problem-flags');

  Future<void> decideProblemFlag(String kind, String id, bool remove) =>
      _authorized('POST', '/admin/problem-flags/$kind/$id',
          body: {'remove': remove});

  // Prices -------------------------------------------------------------------
  Future<List<Map<String, dynamic>>> comparePrices(String words, String group) =>
      _getList('/prices?group=$group&q=${Uri.encodeQueryComponent(words)}');

  // Profiles and ticks ---------------------------------------------------------
  Future<Map<String, dynamic>> publicProfile(String id) async =>
      await hasSessionSafe() ? _authorized('GET', '/users/$id/profile') : _request('GET', '/users/$id/profile');

  Future<List<PostSummary>> postsBy(String id) async =>
      (await (await hasSessionSafe() ? _authorizedList('/users/$id/posts') : _getList('/users/$id/posts')))
          .map(PostSummary.fromJson)
          .toList();

  Future<List<Map<String, dynamic>>> peopleOf(String id, String which) => _authorizedList('/users/$id/$which');

  Future<Map<String, dynamic>> findPerson(String username) =>
      _authorized('GET', '/people/${Uri.encodeComponent(username.replaceAll('@', ''))}');

  Future<Map<String, dynamic>> getFriends() => _authorized('GET', '/friends');

  Future<List<Map<String, dynamic>>> getBlocked() => _authorizedList('/blocks');

  Future<void> setBlocked(String userId, bool on) => _authorized(on ? 'PUT' : 'DELETE', '/users/$userId/block');

  Future<void> postListing({required bool job, required Map<String, dynamic> fields}) =>
      _authorized('POST', job ? '/work' : '/rentals', body: fields);

  Future<List<Map<String, dynamic>>> myListings() => _authorizedList('/listings/mine');

  Future<void> removeListing(String kind, String id) => _authorized('DELETE', '/listings/$kind/$id');

  Future<void> applyToJob(String jobId, String phone, String note) =>
      _authorized('POST', '/work/$jobId/apply', body: {'phone': phone, 'note': note});

  Future<List<Map<String, dynamic>>> applications({required bool received}) =>
      _authorizedList(received ? '/applications/received' : '/applications/mine');

  Future<void> answerApplication(String jobId, String userId, String status) =>
      _authorized('POST', '/applications/$jobId/$userId', body: {'status': status});

  Future<List<Map<String, dynamic>>> getPolls() async =>
      await hasSessionSafe() ? _authorizedList('/polls') : _getList('/polls');

  Future<void> votePoll(String id, int choice) => _authorized('POST', '/polls/$id/vote', body: {'choice': choice});

  Future<List<Map<String, dynamic>>> getChat(String userId) => _authorizedList('/chat/$userId');

  Future<void> sendChat(String userId, String body, {double? lat, double? lng}) =>
      _authorized('POST', '/chat/$userId', body: {'body': body, 'lat': lat, 'lng': lng});

  Future<void> showMe(double lat, double lng, String goingTo) =>
      _authorized('PUT', '/me/presence', body: {'lat': lat, 'lng': lng, 'going_to': goingTo});

  Future<void> hideMe() => _authorized('DELETE', '/me/presence');

  Future<void> setBio(String bio) => _authorized('PUT', '/users/me/bio', body: {'bio': bio.trim()});

  Future<void> requestTick(String badge, String organisation, String note) => _authorized('POST', '/verification/requests',
      body: {'badge': badge, if (organisation.trim().isNotEmpty) 'organisation': organisation.trim(), 'evidence_note': note.trim()});

  Future<List<Map<String, dynamic>>> myTickRequests() => _authorizedList('/verification/requests/mine');

  Future<List<Map<String, dynamic>>> tickRequestsToCheck() => _authorizedList('/admin/verification/requests');

  Future<void> decideTick(String id, bool approve, String note) => _authorized('POST', '/admin/verification/requests/$id/decision',
      body: {'approve': approve, if (note.trim().isNotEmpty) 'review_note': note.trim()});

  // Green Kumari -------------------------------------------------------------
  Future<Map<String, dynamic>> getGreen() async => await hasSessionSafe()
      ? _authorized('GET', '/green')
      : _request('GET', '/green');

  Future<Map<String, dynamic>> addTrees(Map<String, dynamic> trees) => _authorized('POST', '/green/trees', body: trees);

  Future<Map<String, dynamic>> removeTrees(String id) => _authorized('DELETE', '/green/trees/$id');

  Future<Map<String, dynamic>> setPledge(bool on) => _authorized(on ? 'PUT' : 'DELETE', '/green/pledge');

  // Charity ------------------------------------------------------------------
  Future<Map<String, dynamic>> getCharity() async => await hasSessionSafe()
      ? _authorized('GET', '/charity')
      : _request('GET', '/charity');

  Future<void> saveCharity(Map<String, dynamic> charity) => _authorized('PUT', '/charity/mine', body: charity);

  Future<void> leaveCharity() => _authorized('DELETE', '/charity/mine');

  Future<void> offerFood(Map<String, dynamic> gift) => _authorized('POST', '/charity/food', body: gift);

  Future<void> actOnFood(String id, String action) => _authorized('POST', '/charity/food/$id/$action');

  Future<List<Map<String, dynamic>>> getCharitiesToCheck() => _authorizedList('/admin/charities');

  Future<void> decideCharity(String id, bool approve) =>
      _authorized('POST', '/admin/charities/$id/${approve ? 'approve' : 'reject'}');

  // Lost and found, blood ---------------------------------------------------
  Future<List<Map<String, dynamic>>> getBoard({bool blood = false, bool mine = false}) async {
    if (mine) return _authorizedList('/board/mine');
    final path = blood ? '/board?kind=blood' : '/board';
    return await hasSessionSafe() ? _authorizedList(path) : _getList(path);
  }

  Future<Map<String, dynamic>> getBoardPost(String id) async =>
      await hasSessionSafe()
          ? _authorized('GET', '/board/$id')
          : _request('GET', '/board/$id');

  Future<Map<String, dynamic>> addToBoard(Map<String, dynamic> post) =>
      _authorized('POST', '/board', body: post);

  Future<Map<String, dynamic>> answerBoardPost(String id, String note, String phone) =>
      _authorized('POST', '/board/$id/reply', body: {'note': note, 'phone': phone});

  Future<Map<String, dynamic>> takeBackAnswer(String id) =>
      _authorized('DELETE', '/board/$id/reply');

  Future<Map<String, dynamic>> closeBoardPost(String id) =>
      _authorized('POST', '/board/$id/close');

  Future<void> deleteBoardPost(String id) => _authorized('DELETE', '/board/$id');

  Future<void> flagBoardPost(String id, String reason) =>
      _authorized('POST', '/board/$id/flag', body: {'reason': reason});

  Future<List<Map<String, dynamic>>> getBoardFlags() =>
      _authorizedList('/admin/board-flags');

  Future<void> decideBoardFlag(String id, bool remove) =>
      _authorized('POST', '/admin/board-flags/$id', body: {'remove': remove});

  Future<Map<String, dynamic>> bloodDonor() => _authorized('GET', '/blood-donor');

  Future<Map<String, dynamic>> setBloodDonor(String? group) => group == null
      ? _authorized('DELETE', '/blood-donor')
      : _authorized('PUT', '/blood-donor',
          body: {'blood_group': group, 'adult': true});

  // Deleting the account -----------------------------------------------------
  Future<Map<String, dynamic>> beforeDeletingAccount() =>
      _authorized('GET', '/users/me/deletion');

  Future<void> deleteMyAccount(String username, String password) =>
      _authorized('POST', '/users/me/deletion',
          body: {'username': username, 'password': password});

  /// Photos come back as a path on the API server.
  static String? absolute(String? url) => url != null && url.startsWith('/')
      ? Uri.parse(instance.baseUrl).resolve(url).toString()
      : url;

  Future<Set<String>> readSavedPlaces() async => {
        for (final id in jsonDecode(
            await _kept('saved_places') ?? '[]') as List<dynamic>)
          id as String
      };

  Future<void> writeSavedPlaces(Set<String> ids) =>
      _storage.write(key: 'saved_places', value: jsonEncode(ids.toList()));

  Future<List<Notice>> getNotices() async =>
      (await _getList('/announcements')).map(Notice.fromJson).toList();

  // Salons -----------------------------------------------------------------
  Future<List<Map<String, dynamic>>> getSalons() => _getList('/salons');

  Future<List<Map<String, dynamic>>> getShops([String? kind]) =>
      _getList(kind == null ? '/shops' : '/shops?kind=$kind');

  Future<List<Map<String, dynamic>>> getHomeFood() => _getList('/homefood');

  Future<Map<String, dynamic>> rentQuote(
          String id, String itemId, String start, String end, int units) =>
      _request('GET',
          '/salons/$id/quote?item_id=${Uri.encodeQueryComponent(itemId)}&start=$start&end=$end&units=$units');

  Future<Map<String, dynamic>> rentPlace(
          String id, Map<String, dynamic> body) =>
      _authorized('POST', '/salons/$id/rentals', body: body);

  // Alerts -----------------------------------------------------------------
  Future<Map<String, dynamic>> getAlerts(String language) =>
      _authorized('GET', '/alerts?language=$language');

  Future<void> markAlertsRead() => _authorized('POST', '/alerts/read');

  /// False when the browser did not give permission.
  /// Gives this phone a key for fetching alerts, or tells the server who uses it now.
  Future<void> _linkPhone({bool guest = false}) async {
    final key = await phoneKey();
    final body = {if (key.isNotEmpty) 'key': key, 'language': tamilOn.value ? 'ta' : 'en'};
    final r = !guest && await hasSessionSafe()
        ? await _authorized('POST', '/push/phones', body: body)
        : await _request('POST', '/push/phones', body: body);
    await savePhone(r['key'] as String, baseUrl, r['now'] as String);
  }

  /// Runs each time the Android app opens. Asks for permission once, a little later.
  Future<void> startPhoneAlerts() async {
    if (!phoneAlerts) return;
    try {
      if (await pushState() == 'on') {
        await _linkPhone();
      } else if (await firstAsk()) {
        await Future<void>.delayed(const Duration(seconds: 6));
        if (await askAlerts() == 'yes') await _linkPhone();
      }
    } catch (_) {
      // The next time the app opens tries again.
    }
  }

  /// After someone signs in, their own alerts come to this phone too.
  Future<void> _phoneIsMine() async {
    if (!phoneAlerts) return;
    try {
      if (await pushState() == 'on') await _linkPhone();
    } catch (_) {
      // Linked when the app opens next.
    }
  }

  Future<bool> turnOnPush(String language) async {
    if (phoneAlerts) {
      final answer = await askAlerts();
      if (answer == 'settings') await openAlertSettings();
      if (answer != 'yes') return false;
      await _linkPhone();
      return true;
    }
    final key = (await _request('GET', '/push/key'))['key'] as String;
    final answer = await startPush(key);
    if (answer.isEmpty) return false;
    final s = jsonDecode(answer) as Map<String, dynamic>;
    await _authorized('POST', '/push/subscriptions', body: {
      'endpoint': s['endpoint'],
      'p256dh': s['keys']['p256dh'],
      'auth': s['keys']['auth'],
      'language': language,
    });
    return true;
  }

  Future<void> turnOffPush() async {
    final endpoint = await stopPush();
    if (endpoint.isNotEmpty && phoneAlerts) {
      await _request('POST', '/push/phones/remove', body: {'key': endpoint});
    } else if (endpoint.isNotEmpty) {
      await _authorized('POST', '/push/unsubscribe',
          body: {'endpoint': endpoint});
    }
  }

  Future<void> testPush() async {
    await _authorized('POST', '/push/test');
    await checkAlerts();
  }

  Future<Map<String, dynamic>> orderFromShop(
          String id, Map<String, dynamic> body) =>
      _authorized('POST', '/salons/$id/orders', body: body);

  Future<Map<String, dynamic>> getSalon(String id) async =>
      await hasSessionSafe()
          ? _authorized('GET', '/salons/$id')
          : _request('GET', '/salons/$id');

  Future<bool> hasSessionSafe() async {
    try {
      return await hasSession();
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getSalonSlots(
          String id, String serviceId, String day) =>
      _request('GET',
          '/salons/$id/slots?service_id=${Uri.encodeQueryComponent(serviceId)}&day=$day');

  Future<Map<String, dynamic>> bookSalon(
          String id, Map<String, dynamic> body) =>
      _authorized('POST', '/salons/$id/bookings', body: body);

  Future<List<Map<String, dynamic>>> getSalonBookings({String? salonId}) =>
      _authorizedList(
          salonId == null ? '/salon-bookings' : '/salons/$salonId/bookings');

  Future<Map<String, dynamic>> changeSalonBooking(String id, String status,
          [String reason = '']) =>
      _authorized('PATCH', '/salon-bookings/$id',
          body: {'status': status, 'reason': reason});

  Future<Map<String, dynamic>> reviewSalon(
          String id, int rating, String body, {String role = ''}) =>
      _authorized('POST', '/salons/$id/reviews',
          body: {'rating': rating, 'body': body, 'role': role});

  Future<void> deleteSalonReview(String id) =>
      _authorized('DELETE', '/salons/$id/reviews/mine');

  Future<void> claimSalon(String id, String phone, String message) =>
      _authorized('POST', '/salons/$id/claim',
          body: {'phone': phone, 'message': message});

  Future<Map<String, dynamic>> getMySalons() =>
      _authorized('GET', '/salons/mine');

  Future<Map<String, dynamic>> saveSalon(
          String? id, Map<String, dynamic> body) =>
      id == null
          ? _authorized('POST', '/salons', body: body)
          : _authorized('PUT', '/salons/$id', body: body);

  Future<Map<String, dynamic>> getSalonQueue() =>
      _authorized('GET', '/admin/salons/pending');

  Future<void> decideSalon(String kind, String id, bool approve,
          [String? note]) =>
      _authorized('POST', '/admin/$kind/$id/decision',
          body: {'approve': approve, 'review_note': note});

  /// The mobile number typed last time, kept only on this device.
  Future<String> readMyPhone() async =>
      await _kept('my_phone') ?? '';
  Future<void> writeMyPhone(String phone) =>
      _storage.write(key: 'my_phone', value: phone);

  /// Dam levels. Falls back to the last report kept on this device.
  Future<Map<String, dynamic>> getDams() async {
    try {
      final report = await _request('GET', '/dams');
      try {
        await _storage.write(key: 'dams', value: jsonEncode(report));
      } catch (_) {
        // Only the offline copy is lost.
      }
      return report;
    } on ApiException {
      String? kept;
      try {
        kept = await _kept('dams');
      } catch (_) {}
      if (kept == null) rethrow;
      return {
        ...jsonDecode(kept) as Map<String, dynamic>,
        'offline': true,
        'updating': false,
      };
    }
  }

  Future<DateTime?> noticesSeenAt() async =>
      DateTime.tryParse(await _kept('notices_seen') ?? '');

  Future<void> markNoticesSeen(DateTime at) =>
      _storage.write(key: 'notices_seen', value: at.toUtc().toIso8601String());

  Future<List<String>>? _providers;

  /// Social sign-in that is switched on for this site.
  Future<List<String>> signInProviders() => _providers ??= () async {
        try {
          final r = await _read(Uri.parse('$baseUrl/auth/providers'));
          return (jsonDecode(r.body) as List).cast<String>();
        } catch (_) {
          _providers = null;
          return const <String>[];
        }
      }();

  /// Why the last social sign-in did not finish, shown once.
  String signInNote = '';

  /// Goes up each time a social sign-in comes back to the open app.
  final socialReturned = ValueNotifier<int>(0);
  bool _returned = false;

  /// Leaves for the provider's own page. The secret stays in this browser.
  Future<Uri> socialSignInUrl(String provider) async {
    final random = Random.secure();
    final verifier = base64Url
        .encode(List.generate(48, (_) => random.nextInt(256)))
        .replaceAll('=', '');
    await _storage.write(key: 'oauth_verifier', value: verifier);
    final challenge = base64Url
        .encode((await Sha256().hash(utf8.encode(verifier))).bytes)
        .replaceAll('=', '');
    return Uri.parse('$baseUrl/auth/oauth/$provider/start').replace(
        queryParameters: {'challenge': challenge, 'web': kIsWeb ? Uri.base.origin : 'naanjil://signin'});
  }

  /// Finishes a social sign-in when the provider has just sent someone back.
  Future<void> finishSocialSignIn([Uri? link]) async {
    if (link == null) {
      if (_returned) return;
      _returned = true;
      // The app may be open already when the browser sends someone back to it.
      onLink((uri) async {
        signInNote = '';
        await finishSocialSignIn(uri);
        if (await hasSession()) {
          try {
            currentUser = await me();
          } catch (_) {
            signInNote = 'Sign-in did not finish. Please try again.';
          }
        }
        socialReturned.value++;
      });
      link = await firstLink() ?? Uri.base;
    }
    final code = link.queryParameters['login_code'];
    final error = link.queryParameters['login_error'];
    if (code == null && error == null) return;
    cleanAddressBar();
    if (error != null) {
      signInNote = switch (error) {
        'cancelled' => 'Sign-in was cancelled.',
        'blocked' => 'This account is blocked.',
        'unavailable' => 'That sign-in is not available right now.',
        _ => 'Sign-in did not finish. Please try again.',
      };
      return;
    }
    final verifier = await _kept('oauth_verifier');
    await _storage.delete(key: 'oauth_verifier');
    if (verifier == null) return;
    try {
      await _saveTokens(await _request('POST', '/auth/oauth/exchange',
          body: {'code': code, 'verifier': verifier}));
    } on ApiException catch (e) {
      signInNote = e.message;
    }
  }

  Future<VaultData> getVault() async =>
      VaultData.fromJson(await _authorized('GET', '/vault'));
  Future<void> createVault(VaultKeyData key) =>
      _authorized('POST', '/vault', body: key.toJson());
  Future<void> deleteVault() => _authorized('DELETE', '/vault');
  Future<void> deleteDocument(String id) =>
      _authorized('DELETE', '/vault/documents/$id');

  Future<Uint8List> getDocument(String id) async {
    await me(); // refreshes an expired token first
    final token = await _kept('access_token');
    final r = await http.get(Uri.parse('$baseUrl/vault/documents/$id'),
        headers: {'Authorization': 'Bearer $token'});
    if (r.statusCode != 200) {
      throw ApiException('This document did not load. Try again.',
          statusCode: r.statusCode);
    }
    return r.bodyBytes;
  }

  Future<void> addDocument(
      {required String id,
      required String meta,
      required Uint8List data}) async {
    await me();
    final token = await _kept('access_token');
    final request =
        http.MultipartRequest('POST', Uri.parse('$baseUrl/vault/documents'))
          ..headers['Authorization'] = 'Bearer $token'
          ..fields.addAll({'id': id, 'meta': meta})
          ..files.add(
              http.MultipartFile.fromBytes('data', data, filename: 'data'));
    http.Response r;
    try {
      r = await http.Response.fromStream(
          await request.send().timeout(const Duration(seconds: 120)));
    } catch (_) {
      throw const ApiException(
          'The document did not upload. Check your connection and try again.');
    }
    if (r.statusCode != 201) {
      Object? detail;
      try {
        detail = (jsonDecode(r.body) as Map)['detail'];
      } catch (_) {}
      throw ApiException(
          detail is Map
              ? detail['message'] as String
              : 'The document was not saved. Try again.',
          statusCode: r.statusCode);
    }
  }

  Future<bool> restoreSession() async {
    await finishSocialSignIn();
    if (!await hasSession()) return false;
    final known = await _kept('user');
    if (known != null) {
      // Open straight away and check with the server behind the scenes.
      try {
        currentUser =
            SessionUser.fromJson(jsonDecode(known) as Map<String, dynamic>);
        unawaited(me().then((_) {}, onError: (Object error) async {
          if (error is ApiException && error.statusCode == 401) await logout();
        }));
        return true;
      } catch (_) {
        await _storage.delete(key: 'user');
      }
    }
    try {
      currentUser = await me();
      return true;
    } on ApiException catch (error) {
      // A sleeping server is not a reason to sign someone out.
      if (error.statusCode == 401) await logout();
      return false;
    }
  }

  Future<SessionUser> login(String username, String password, [String code = '']) async {
    final data = await _request(
      'POST',
      '/auth/login',
      body: {'username': username.trim(), 'password': password, if (code.trim().isNotEmpty) 'code': code.trim()},
    );
    await _saveTokens(data);
    currentUser = SessionUser.fromJson(data['user'] as Map<String, dynamic>);
    return currentUser!;
  }

  Future<void> resetPassword(String username, String code, String newPassword) => _request('POST', '/auth/reset-password',
      body: {'username': username.trim(), 'code': code.trim(), 'new_password': newPassword});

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
    bool showName = false,
    double? latitude,
    double? longitude,
  }) async {
    final data = await _authorized('POST', '/complaints', body: {
      'show_name': showName,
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
    final token = await _kept('access_token');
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
    final token = await _kept('access_token');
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
          'Cannot reach Naanjil. Showing saved places.');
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

  Future<List<Map<String, dynamic>>> getCityEvents({bool mine = false}) async =>
      mine || await hasSessionSafe()
          ? _authorizedList(mine ? '/city-events/mine' : '/city-events')
          : _getList('/city-events');

  Future<Map<String, dynamic>> getCityEvent(String id) async =>
      await hasSessionSafe()
          ? _authorized('GET', '/city-events/$id')
          : _request('GET', '/city-events/$id');

  Future<Map<String, dynamic>> addCityEvent(Map<String, dynamic> body) =>
      _authorized('POST', '/city-events', body: body);

  Future<Map<String, dynamic>> goToEvent(String id, bool on) =>
      _authorized(on ? 'POST' : 'DELETE', '/city-events/$id/going');

  Future<Map<String, dynamic>> cancelCityEvent(String id) =>
      _authorized('POST', '/city-events/$id/cancel');

  Future<void> deleteCityEvent(String id) =>
      _authorized('DELETE', '/city-events/$id');

  Future<List<Map<String, dynamic>>> getPendingEvents() =>
      _authorizedList('/admin/city-events/pending');

  Future<void> decideEvent(String id, bool approve, [String? note]) =>
      _authorized('POST', '/admin/city-events/$id/decision',
          body: {'approve': approve, 'review_note': note});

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

  Future<BookingSummary> setBookingStatus(String bookingId, String status) async =>
      BookingSummary.fromJson(await _authorized('PATCH', '/bookings/$bookingId', body: {'status': status}));

  Future<Map<String, dynamic>> myWorkerListing() => _authorized('GET', '/me/worker');

  Future<void> saveWorkerListing(Map<String, dynamic> listing) => _authorized('PUT', '/me/worker', body: listing);

  Future<void> leaveWork() => _authorized('DELETE', '/me/worker');

  Future<BookingSummary> cancelBooking(String bookingId) async =>
      BookingSummary.fromJson(await _authorized('PATCH', '/bookings/$bookingId',
          body: {'status': 'cancelled'}));

  Future<void> logout() async {
    try {
      // The next person on this browser must not get these alerts.
      if (!phoneAlerts) {
        await turnOffPush().timeout(const Duration(seconds: 4));
      } else if (await pushState() == 'on') {
        // City announcements stay on. This person's own alerts stop.
        await _linkPhone(guest: true).timeout(const Duration(seconds: 8));
      }
    } catch (_) {
      // Signing out always goes on.
    }
    currentUser = null;
    // Saved places and other settings on this device stay.
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
    await _storage.delete(key: 'user');
    await _storage.delete(key: 'my_phone');
  }

  Future<Map<String, dynamic>> _authorized(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    var token = await _kept('access_token');
    if (token == null) throw const ApiException('Please sign in to continue.');
    try {
      return await _request(method, path, body: body, token: token);
    } on ApiException catch (error) {
      if (error.statusCode != 401) rethrow;
      token = await _refresh(token);
      return _request(method, path, body: body, token: token);
    }
  }

  Future<List<Map<String, dynamic>>> _getList(String path) async {
    try {
      final response = await _read(Uri.parse('$baseUrl$path'));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException('Could not load content.',
            statusCode: response.statusCode);
      }
      final items = jsonDecode(response.body) as List<dynamic>;
      return items.cast<Map<String, dynamic>>();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Cannot reach Naanjil right now.');
    }
  }

  Future<List<Map<String, dynamic>>> _authorizedList(String path) async {
    var token = await _kept('access_token');
    if (token == null) throw const ApiException('Please sign in to continue.');
    try {
      final response = await _read(Uri.parse('$baseUrl$path'), {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });
      if (response.statusCode == 401) {
        token = await _refresh(token);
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
      throw const ApiException('Cannot reach Naanjil right now.');
    }
  }

  Future<String>? _renewing;

  /// Renews the session once, however many requests found [used] expired.
  /// A renewal token works a single time, so a second try would sign out.
  Future<String> _refresh(String used) =>
      _renewing ??= _renew(used).whenComplete(() => _renewing = null);

  Future<String> _renew(String used) async {
    final current = await _kept('access_token');
    if (current != null && current != used) return current;
    final refreshToken = await _kept('refresh_token');
    if (refreshToken == null) {
      throw const ApiException(
          'Your session has expired. Please sign in again.');
    }
    try {
      final data = await _request('POST', '/auth/refresh',
          body: {'refresh_token': refreshToken});
      await _saveTokens(data);
      return data['access_token'] as String;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        // Another tab may have renewed it a moment ago.
        final latest = await _kept('access_token');
        if (latest != null && latest != used) return latest;
        await logout();
      }
      // Losing the network for a moment is not a reason to sign out.
      rethrow;
    }
  }

  Future<void> _saveTokens(Map<String, dynamic> data) async {
    // One at a time: on a new browser the first write makes the key that locks
    // the others, and writing together can leave them unreadable.
    await _storage.write(key: 'access_token', value: data['access_token'] as String);
    await _storage.write(key: 'refresh_token', value: data['refresh_token'] as String);
    if (data['user'] != null) {
      await _storage.write(key: 'user', value: jsonEncode(data['user']));
      unawaited(_phoneIsMine());
    }
  }

  /// The free server sleeps when idle and restarts on every update, and for up to
  /// a minute it answers without the headers a browser needs. Reading again is
  /// safe, so reads wait and retry. Writes are never repeated.
  static const _wakeWaits = [2, 5, 10, 20];

  static Future<http.Response> _read(Uri uri, [Map<String, String>? headers]) async {
    for (var i = 0;; i++) {
      try {
        final response = await http.get(uri, headers: headers);
        // While the server wakes up, the host answers for it with a web page.
        final waking = const [502, 503, 504].contains(response.statusCode) || (response.headers['content-type'] ?? '').startsWith('text/html');
        if (i == _wakeWaits.length || !waking) {
          return response;
        }
      } catch (_) {
        if (i == _wakeWaits.length) rethrow;
      }
      await Future<void>.delayed(Duration(seconds: _wakeWaits[i]));
    }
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
        _ => await _read(uri, headers),
      };
    } catch (_) {
      throw const ApiException(
          'Cannot reach Naanjil. Check that the API is running.');
    }
    Object? raw;
    try {
      raw = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      // A waking or failing server answers with a web page instead.
      throw ApiException('Naanjil did not answer properly. Try again in a minute.', statusCode: response.statusCode);
    }
    final decoded = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decoded['detail'];
      final message = detail is List
          ? _fieldProblem(detail)
          : detail is Map<String, dynamic>
          ? detail['message'] as String?
          : detail is String
              ? detail
              : null;
      throw ApiException(message ?? 'Something went wrong.',
          statusCode: response.statusCode);
    }
    return decoded;
  }

  /// Turns the server's list of rejected fields into something readable.
  static String? _fieldProblem(List<dynamic> problems) {
    final first = problems.firstOrNull;
    if (first is! Map) return null;
    // Messages the server wrote itself are already in plain words.
    final said = '${first['msg']}';
    if (said.startsWith('Value error, ')) return said.substring(13);
    return switch ((first['loc'] as List?)?.lastOrNull) {
      'username' =>
        'Username: use 3 to 30 English letters, numbers or _ with no spaces.',
      'password' => 'Password: use at least 10 characters.',
      'full_name' => 'Enter your full name.',
      'locality' => 'Enter your town.',
      _ => 'Please check what you typed and try again.',
    };
  }
}
