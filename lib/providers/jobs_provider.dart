import 'package:flutter/material.dart';
import '../services/local_db.dart';

class JobModel {
  final int id;
  final String title;
  final String company;
  final String recruiter;
  final String description;
  final String criteria;
  final String location;
  final String salary;
  final DateTime postedAt;
  final List<String> applicants; // list of candidate usernames who applied

  JobModel({
    required this.id,
    required this.title,
    required this.company,
    required this.recruiter,
    required this.description,
    required this.criteria,
    required this.location,
    required this.salary,
    required this.postedAt,
    required this.applicants,
  });

  factory JobModel.fromJson(Map<String, dynamic> json) {
    return JobModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title'] as String? ?? '',
      company: json['company'] as String? ?? '',
      recruiter: json['recruiter'] as String? ?? '',
      description: json['description'] as String? ?? '',
      criteria: json['criteria'] as String? ?? '',
      location: json['location'] as String? ?? '',
      salary: json['salary'] as String? ?? '',
      postedAt: json['posted_at'] != null ? DateTime.parse(json['posted_at'] as String) : DateTime.now(),
      applicants: json['applicants'] != null ? List<String>.from(json['applicants'] as Iterable) : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'company': company,
      'recruiter': recruiter,
      'description': description,
      'criteria': criteria,
      'location': location,
      'salary': salary,
      'posted_at': postedAt.toIso8601String(),
      'applicants': applicants,
    };
  }
}

class JobsProvider extends ChangeNotifier {
  final LocalDatabase _db = LocalDatabase();
  List<JobModel> _jobs = [];
  bool _isLoading = false;

  List<JobModel> get jobs => _jobs;
  bool get isLoading => _isLoading;

  Future<void> fetchJobs() async {
    _isLoading = true;
    notifyListeners();

    try {
      final List<JobModel> list = [];
      final jobsBox = _db.jobsBox;

      for (var key in jobsBox.keys) {
        final Map<dynamic, dynamic>? record = jobsBox.get(key);
        if (record != null) {
          final Map<String, dynamic> cleanRecord = Map<String, dynamic>.from(record);
          final job = JobModel.fromJson(cleanRecord);

          // Verify if recruiter is valid (either 'recruiter' user or exists in usersBox and has is_company == true)
          final recUser = _db.usersBox.get(job.recruiter);
          final bool isValidRecruiter = job.recruiter == 'recruiter' ||
              (recUser != null && recUser['is_company'] == true);

          if (isValidRecruiter && job.id != 1 && job.id != 2) {
            list.add(job);
          }
        }
      }

      // Sort by postedAt desc
      list.sort((a, b) => b.postedAt.compareTo(a.postedAt));
      _jobs = list;
    } catch (e) {
      print('Error fetching jobs: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> postJob({
    required String title,
    required String company,
    required String description,
    required String criteria,
    required String location,
    required String salary,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username') ?? 'recruiter';
      final int jobId = DateTime.now().millisecondsSinceEpoch;

      final newJob = {
        'id': jobId,
        'title': title,
        'company': company,
        'recruiter': currentUsername,
        'description': description,
        'criteria': criteria,
        'location': location,
        'salary': salary,
        'posted_at': DateTime.now().toIso8601String(),
        'applicants': [],
      };

      await _db.jobsBox.put(jobId.toString(), newJob);
      await fetchJobs();
      return true;
    } catch (e) {
      print('Error posting job: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteJob(int jobId) async {
    try {
      await _db.jobsBox.delete(jobId);
      await _db.jobsBox.delete(jobId.toString());
      await fetchJobs();
      return true;
    } catch (e) {
      print('Error deleting job: $e');
      return false;
    }
  }

  Future<bool> applyForJob(int jobId) async {
    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) return false;

      final record = _db.jobsBox.get(jobId) ?? _db.jobsBox.get(jobId.toString());
      if (record != null) {
        final Map<String, dynamic> updatedJob = Map<String, dynamic>.from(record);
        final List<String> applicants = List<String>.from(updatedJob['applicants'] ?? []);
        if (!applicants.contains(currentUsername)) {
          applicants.add(currentUsername);
          updatedJob['applicants'] = applicants;
          
          dynamic key = jobId;
          if (!_db.jobsBox.containsKey(jobId) && _db.jobsBox.containsKey(jobId.toString())) {
            key = jobId.toString();
          }
          await _db.jobsBox.put(key, updatedJob);
          await fetchJobs();
          return true;
        }
      }
    } catch (e) {
      print('Error applying for job: $e');
    }
    return false;
  }
}
