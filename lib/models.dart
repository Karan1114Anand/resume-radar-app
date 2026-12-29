import 'services/job_profiles_data.dart';

class ResumeProfile {
  final String fullName;
  final String email;
  final String phone;
  final List<String> skills;
  final List<Experience> experience;
  final List<Education> education;
  final List<String> projects;

  ResumeProfile({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.skills,
    required this.experience,
    required this.education,
    required this.projects,
  });

  factory ResumeProfile.fromJson(Map<String, dynamic> j) => ResumeProfile(
        fullName: j['full_name'] ?? '',
        email: j['email'] ?? '',
        phone: j['phone'] ?? '',
        skills: List<String>.from(j['skills'] ?? []),
        experience: (j['experience'] as List? ?? [])
            .map((e) => Experience.fromJson(e))
            .toList(),
        education: (j['education'] as List? ?? [])
            .map((e) => Education.fromJson(e))
            .toList(),
        projects: List<String>.from(j['projects'] ?? []),
      );

  Map<String, dynamic> toJson() => {
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'skills': skills,
        'experience': experience.map((e) => e.toJson()).toList(),
        'education': education.map((e) => e.toJson()).toList(),
        'projects': projects,
      };
}

class Experience {
  final String company;
  final String role;
  final String duration;
  final String description;

  Experience({
    required this.company,
    required this.role,
    required this.duration,
    required this.description,
  });

  factory Experience.fromJson(Map<String, dynamic> j) => Experience(
        company: j['company'] ?? '',
        role: j['role'] ?? '',
        duration: j['duration'] ?? '',
        description: j['description'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'company': company,
        'role': role,
        'duration': duration,
        'description': description,
      };
}

class Education {
  final String institution;
  final String degree;
  final String year;

  Education({required this.institution, required this.degree, required this.year});

  factory Education.fromJson(Map<String, dynamic> j) => Education(
        institution: j['institution'] ?? '',
        degree: j['degree'] ?? '',
        year: j['year'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'institution': institution,
        'degree': degree,
        'year': year,
      };
}

class Job {
  final String title;
  final String company;
  final String location;
  final String workMode;
  final int matchScore;
  final String matchReason;
  final String postedDate;
  final String url;

  Job({
    required this.title,
    required this.company,
    required this.location,
    required this.workMode,
    required this.matchScore,
    required this.matchReason,
    required this.postedDate,
    required this.url,
  });

  factory Job.fromJson(Map<String, dynamic> j) => Job(
        title: j['title'] ?? '',
        company: j['company'] ?? '',
        location: j['location'] ?? '',
        workMode: j['work_mode'] ?? '',
        matchScore: (j['match_score'] ?? 0) is int
            ? j['match_score']
            : (j['match_score'] as num).toInt(),
        matchReason: j['match_reason'] ?? '',
        postedDate: j['posted_date'] ?? '',
        url: j['url'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'company': company,
        'location': location,
        'work_mode': workMode,
        'match_score': matchScore,
        'match_reason': matchReason,
        'posted_date': postedDate,
        'url': url,
      };

  String get key => url.isNotEmpty ? url : '$company·$title';
}

class Contact {
  final bool found;
  final String? name;
  final String? title;
  final String? linkedinUrl;
  final String? email;
  final String? confidence;

  Contact({
    required this.found,
    this.name,
    this.title,
    this.linkedinUrl,
    this.email,
    this.confidence,
  });

  factory Contact.fromJson(Map<String, dynamic> j) => Contact(
        found: j['found'] ?? false,
        name: j['name'],
        title: j['title'],
        linkedinUrl: j['linkedin_url'],
        email: j['email'],
        confidence: j['confidence'],
      );

  Map<String, dynamic> toJson() => {
        'found': found,
        if (name != null) 'name': name,
        if (title != null) 'title': title,
        if (linkedinUrl != null) 'linkedin_url': linkedinUrl,
        if (email != null) 'email': email,
        if (confidence != null) 'confidence': confidence,
      };
}

class GeneratedEmail {
  final String subject;
  final String body;

  GeneratedEmail({required this.subject, required this.body});

  factory GeneratedEmail.fromJson(Map<String, dynamic> j) =>
      GeneratedEmail(subject: j['subject'] ?? '', body: j['body'] ?? '');

  Map<String, dynamic> toJson() => {'subject': subject, 'body': body};
}

class OutreachDraft {
  final Contact contact;
  final GeneratedEmail email;

  OutreachDraft({required this.contact, required this.email});

  factory OutreachDraft.fromJson(Map<String, dynamic> j) => OutreachDraft(
        contact: Contact.fromJson(j['contact']),
        email: GeneratedEmail.fromJson(j['email']),
      );

  Map<String, dynamic> toJson() => {'contact': contact.toJson(), 'email': email.toJson()};
}

/// Field-of-work choices: id -> label, straight from the search definitions.
final jobProfiles = <String, String>{
  auto: 'Auto-detect',
  for (final p in jobProfileDefs) p.id: p.label,
};

const quickCities = [
  'Remote',
  'Bangalore',
  'Mumbai',
  'Delhi NCR',
  'Hyderabad',
  'Pune',
  'Chennai',
  'Kolkata',
  'Ahmedabad',
  'Gurgaon',
  'Noida',
  'London',
  'New York',
  'San Francisco',
  'Seattle',
  'Toronto',
  'Berlin',
  'Amsterdam',
  'Dublin',
  'Singapore',
  'Dubai',
  'Sydney',
  'Tokyo',
];

/// Offered as you type in the city box; anything else can be typed too.
const citySuggestions = [
  ...quickCities,
  'India',
  'Jaipur',
  'Chandigarh',
  'Indore',
  'Kochi',
  'Coimbatore',
  'Thiruvananthapuram',
  'Lucknow',
  'Nagpur',
  'Bhubaneswar',
  'Visakhapatnam',
  'Mysore',
  'Vadodara',
  'Surat',
  'Goa',
  'Mangalore',
  'Bhopal',
  'Patna',
  'United States',
  'Austin',
  'Boston',
  'Chicago',
  'Los Angeles',
  'San Jose',
  'San Diego',
  'Denver',
  'Atlanta',
  'Dallas',
  'Washington DC',
  'Vancouver',
  'Montreal',
  'United Kingdom',
  'Manchester',
  'Edinburgh',
  'Cambridge',
  'Europe',
  'Paris',
  'Munich',
  'Hamburg',
  'Zurich',
  'Stockholm',
  'Copenhagen',
  'Oslo',
  'Helsinki',
  'Madrid',
  'Barcelona',
  'Lisbon',
  'Milan',
  'Vienna',
  'Warsaw',
  'Prague',
  'Abu Dhabi',
  'Riyadh',
  'Doha',
  'Tel Aviv',
  'Hong Kong',
  'Shanghai',
  'Seoul',
  'Kuala Lumpur',
  'Jakarta',
  'Bangkok',
  'Manila',
  'Ho Chi Minh City',
  'Melbourne',
  'Auckland',
  'Sao Paulo',
  'Mexico City',
  'Buenos Aires',
  'Cape Town',
  'Nairobi',
  'Lagos',
  'Cairo',
];

const jobTypes = ['Internship', 'Full-time', 'Both'];

/// How recent listings must be: search time range -> label.
const postedWindows = {'week': 'Past week', 'month': 'Past month', 'year': 'Past year'};
