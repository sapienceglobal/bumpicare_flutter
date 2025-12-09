import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/api_service.dart';
import 'review_bottom_sheet.dart';

final api = ApiService();

/// -------------------------
/// ⭐ MAIN REVIEW CARD
/// -------------------------
Widget buildReviewCard(BuildContext context, dynamic r, Color primaryColor, Function refresh) {
  final user = r["user"]?["name"] ?? "Customer";
  final comment = r["comment"] ?? "";
  final rating = (r["rating"] ?? 0).toInt();
  final date = DateTime.parse(r["updatedAt"] ?? r["createdAt"]);
  final edited = r["createdAt"] != r["updatedAt"];
  final images = r["images"] ?? [];



  void openReviewSheet(
    BuildContext context, {
    int initialRating = 0,
    String initialComment = "",
    String? reviewId,
    onSubmit,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReviewBottomSheet(
        reviewId: reviewId,
        initialRating: initialRating,
        initialComment: initialComment,
        onSubmit: onSubmit,
      ),
    );
  }

  return Card(
    margin: const EdgeInsets.symmetric(vertical: 8),
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// USER + AVATAR
          Row(
            children: [
              CircleAvatar(
                backgroundColor: primaryColor,
                child: Text(
                  user[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                user,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),

          const SizedBox(height: 8),

          /// RATING STARS
          Row(
            children: List.generate(
              5,
              (i) => Icon(
                i < rating ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 16,
              ),
            ),
          ),

          const SizedBox(height: 10),

          /// COMMENT
          Text(
            comment,
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),

          const SizedBox(height: 10),

          /// IMAGES GRID
          if (images.isNotEmpty) buildImageGrid(context, images),

          const SizedBox(height: 10),

          /// DATE + EDIT/DELETE
          Row(
            children: [
              Text(
                "${date.toString().split(' ')[0]}${edited ? " · Edited" : ""}",
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const Spacer(),

              /// EDIT BUTTON
              TextButton(
                onPressed: () {
                  openReviewSheet(
                    context,
                    reviewId: r["_id"],
                    initialRating: r["rating"],
                    initialComment: r["comment"],
                    onSubmit: (rating, comment, List<File> imgs) async {
                      await api.updateReview(r["_id"], rating, comment);
                      refresh(); // ⭐ refresh product page
                    },
                  );
                },
                child: Text("Edit", style: TextStyle(color: primaryColor)),
              ),

              /// DELETE BUTTON
              TextButton(
                onPressed: () async {
                  await api.deleteReview(r["_id"]);
                  refresh(); // ⭐ reviews reload
                },
                child: const Text(
                  "Delete",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// -------------------------
/// ⭐ IMAGE GRID
/// -------------------------
Widget buildImageGrid(BuildContext context, List images) {
  return GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: images.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
    ),
    itemBuilder: (context, i) {
      final url = images[i]["url"];

      return GestureDetector(
        onTap: () => openImageFull(context, url),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            placeholder: (_, __) =>
                Container(color: Colors.grey.shade200),
          ),
        ),
      );
    },
  );
}

/// -------------------------
/// ⭐ FULLSCREEN IMAGE VIEW
/// -------------------------
void openImageFull(BuildContext context, String url) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Center(
            child: InteractiveViewer(
              child: CachedNetworkImage(imageUrl: url),
            ),
          ),
        ),
      ),
    ),
  );
}

/// -------------------------
/// ⭐ SHIMMER
/// -------------------------
Widget buildShimmer() {
  return Column(
    children: List.generate(2, (_) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        height: 100,
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(12),
        ),
      );
    }),
  );
}

/// -------------------------
/// ⭐ ERROR WIDGET
/// -------------------------
Widget buildError(String msg) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.red.shade50,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text("Error: $msg", style: const TextStyle(color: Colors.red)),
  );
}

/// -------------------------
/// ⭐ EMPTY WIDGET
/// -------------------------
Widget buildEmpty() {
  return Column(
    children: const [
      Icon(Icons.rate_review_outlined, size: 50, color: Colors.grey),
      SizedBox(height: 10),
      Text("No reviews yet", style: TextStyle(fontSize: 16)),
    ],
  );
}
