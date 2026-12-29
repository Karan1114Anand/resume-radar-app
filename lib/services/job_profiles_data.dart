/// Discipline titles used to build
/// search queries, and keywords used only to infer a discipline from a résumé
/// when the user picked "Auto".
class JobProfileDef {
  final String id;
  final String label;
  final List<String> titles;
  final List<String> keywords;
  const JobProfileDef({required this.id, required this.label, required this.titles, required this.keywords});
}

const auto = 'Auto';

const jobProfileDefs = <JobProfileDef>[
  JobProfileDef(
    id: 'genai',
    label: 'GenAI / LLM',
    titles: ['generative AI engineer', 'LLM engineer', 'AI engineer'],
    keywords: [
      'llm', 'rag', 'langchain', 'langgraph', 'prompt', 'openai', 'hugging face',
      'transformers', 'vector', 'embedding', 'chromadb', 'pinecone', 'ollama',
      'generative', 'genai', 'fine-tuning', 'agentic',
    ],
  ),
  JobProfileDef(
    id: 'ml',
    label: 'Machine Learning',
    titles: ['machine learning engineer', 'ML engineer', 'applied scientist'],
    keywords: [
      'machine learning', 'scikit-learn', 'sklearn', 'pytorch', 'tensorflow',
      'xgboost', 'model training', 'feature engineering', 'regression',
      'classification', 'reinforcement learning', 'deep learning', 'keras',
    ],
  ),
  JobProfileDef(
    id: 'data-science',
    label: 'Data Science',
    titles: ['data scientist', 'data science analyst'],
    keywords: [
      'data science', 'pandas', 'numpy', 'statistics', 'sql', 'jupyter',
      'a/b testing', 'visualization', 'matplotlib', 'analytics', 'r',
    ],
  ),
  JobProfileDef(
    id: 'data-engineering',
    label: 'Data Engineering',
    titles: ['data engineer', 'analytics engineer'],
    keywords: [
      'etl', 'elt', 'spark', 'airflow', 'dbt', 'kafka', 'snowflake',
      'bigquery', 'warehouse', 'pipeline', 'databricks', 'sql',
    ],
  ),
  JobProfileDef(
    id: 'mlops',
    label: 'MLOps / Platform',
    titles: ['MLOps engineer', 'ML platform engineer'],
    keywords: [
      'mlops', 'docker', 'kubernetes', 'ci/cd', 'terraform', 'aws', 'gcp',
      'azure', 'mlflow', 'monitoring', 'deployment', 'kubeflow', 'sagemaker',
    ],
  ),
  JobProfileDef(
    id: 'cv',
    label: 'Computer Vision',
    titles: ['computer vision engineer', 'perception engineer'],
    keywords: [
      'computer vision', 'opencv', 'yolo', 'image', 'detection',
      'segmentation', 'cnn', 'video', 'ocr',
    ],
  ),
  JobProfileDef(
    id: 'nlp',
    label: 'NLP',
    titles: ['NLP engineer', 'natural language processing engineer'],
    keywords: [
      'nlp', 'natural language', 'spacy', 'nltk', 'tokenization',
      'sentiment', 'named entity', 'text classification', 'bert',
    ],
  ),
  JobProfileDef(
    id: 'backend',
    label: 'Backend / API',
    titles: ['backend engineer', 'software engineer backend'],
    keywords: [
      'fastapi', 'django', 'flask', 'node', 'express', 'rest', 'api',
      'postgres', 'redis', 'microservices', 'java', 'spring', 'go',
    ],
  ),
  JobProfileDef(
    id: 'fullstack',
    label: 'Full-Stack',
    titles: ['full stack developer', 'full stack engineer'],
    keywords: [
      'react', 'next.js', 'typescript', 'javascript', 'tailwind', 'vue',
      'frontend', 'full stack', 'html', 'css', 'node',
    ],
  ),
  JobProfileDef(
    id: 'research',
    label: 'AI Research',
    titles: ['research engineer machine learning', 'AI research scientist'],
    keywords: [
      'research', 'paper', 'publication', 'arxiv', 'novel', 'thesis',
      'state-of-the-art', 'benchmark', 'ablation',
    ],
  ),
  JobProfileDef(
    id: 'frontend',
    label: 'Frontend',
    titles: ['frontend developer', 'frontend engineer'],
    keywords: ['frontend', 'angular', 'svelte', 'webpack', 'redux'],
  ),
  JobProfileDef(
    id: 'mobile',
    label: 'Mobile Apps',
    titles: ['mobile app developer', 'Android developer'],
    keywords: ['flutter', 'android', 'kotlin', 'swift', 'react native'],
  ),
  JobProfileDef(
    id: 'devops',
    label: 'DevOps / Cloud',
    titles: ['DevOps engineer', 'cloud engineer'],
    keywords: ['devops', 'ansible', 'jenkins', 'cloudformation', 'site reliability'],
  ),
  JobProfileDef(
    id: 'security',
    label: 'Cybersecurity',
    titles: ['cybersecurity analyst', 'security engineer'],
    keywords: ['cybersecurity', 'penetration', 'siem', 'owasp', 'incident response'],
  ),
  JobProfileDef(
    id: 'qa',
    label: 'QA / Testing',
    titles: ['QA engineer', 'software test engineer'],
    keywords: ['selenium', 'cypress', 'test automation', 'manual testing', 'quality assurance'],
  ),
  JobProfileDef(
    id: 'embedded',
    label: 'Embedded / IoT',
    titles: ['embedded software engineer', 'firmware engineer'],
    keywords: ['embedded', 'firmware', 'rtos', 'microcontroller', 'stm32', 'arduino'],
  ),
  JobProfileDef(
    id: 'robotics',
    label: 'Robotics',
    titles: ['robotics engineer', 'controls engineer'],
    keywords: ['robotics', 'slam', 'kinematics', 'control systems', 'gazebo'],
  ),
  JobProfileDef(
    id: 'game',
    label: 'Game Development',
    titles: ['game developer', 'Unity developer'],
    keywords: ['unity3d', 'unreal', 'game development', 'godot'],
  ),
  JobProfileDef(
    id: 'blockchain',
    label: 'Blockchain / Web3',
    titles: ['blockchain developer', 'smart contract engineer'],
    keywords: ['blockchain', 'solidity', 'web3', 'smart contract', 'ethereum'],
  ),
  JobProfileDef(
    id: 'data-analyst',
    label: 'Data Analyst',
    titles: ['data analyst', 'business intelligence analyst'],
    keywords: ['power bi', 'tableau', 'dashboards', 'data analysis', 'looker'],
  ),
  JobProfileDef(
    id: 'business-analyst',
    label: 'Business Analyst',
    titles: ['business analyst', 'systems analyst'],
    keywords: ['business analysis', 'requirements gathering', 'stakeholder', 'uml'],
  ),
  JobProfileDef(
    id: 'product',
    label: 'Product Management',
    titles: ['product manager', 'associate product manager'],
    keywords: ['product management', 'roadmap', 'user stories', 'product strategy'],
  ),
  JobProfileDef(
    id: 'project',
    label: 'Project Management',
    titles: ['project manager', 'program coordinator'],
    keywords: ['project management', 'scrum master', 'pmp', 'jira'],
  ),
  JobProfileDef(
    id: 'design',
    label: 'UI / UX Design',
    titles: ['UX designer', 'product designer'],
    keywords: ['figma', 'wireframe', 'prototyping', 'user experience', 'user research'],
  ),
  JobProfileDef(
    id: 'graphic',
    label: 'Graphic Design',
    titles: ['graphic designer', 'visual designer'],
    keywords: ['photoshop', 'illustrator', 'graphic design', 'indesign', 'branding'],
  ),
  JobProfileDef(
    id: 'marketing',
    label: 'Marketing',
    titles: ['digital marketing specialist', 'marketing associate'],
    keywords: ['marketing', 'seo', 'google ads', 'social media', 'campaign'],
  ),
  JobProfileDef(
    id: 'content',
    label: 'Content / Writing',
    titles: ['content writer', 'technical writer'],
    keywords: ['copywriting', 'content writing', 'technical writing', 'editorial'],
  ),
  JobProfileDef(
    id: 'sales',
    label: 'Sales',
    titles: ['sales development representative', 'business development associate'],
    keywords: ['lead generation', 'cold calling', 'b2b sales', 'business development'],
  ),
  JobProfileDef(
    id: 'finance',
    label: 'Finance / Accounting',
    titles: ['financial analyst', 'accountant'],
    keywords: ['accounting', 'financial modeling', 'valuation', 'audit', 'taxation'],
  ),
  JobProfileDef(
    id: 'hr',
    label: 'Human Resources',
    titles: ['HR associate', 'talent acquisition specialist'],
    keywords: ['recruitment', 'talent acquisition', 'payroll', 'onboarding', 'human resources'],
  ),
  JobProfileDef(
    id: 'support',
    label: 'Customer Support',
    titles: ['customer support specialist', 'technical support engineer'],
    keywords: ['customer support', 'help desk', 'technical support', 'zendesk'],
  ),
  JobProfileDef(
    id: 'operations',
    label: 'Operations / Supply Chain',
    titles: ['operations analyst', 'supply chain associate'],
    keywords: ['supply chain', 'logistics', 'procurement', 'inventory', 'six sigma'],
  ),
  JobProfileDef(
    id: 'consulting',
    label: 'Consulting',
    titles: ['consultant', 'associate consultant'],
    keywords: ['consulting', 'case study', 'market research', 'due diligence'],
  ),
  JobProfileDef(
    id: 'mechanical',
    label: 'Mechanical Engineering',
    titles: ['mechanical engineer', 'design engineer mechanical'],
    keywords: ['solidworks', 'autocad', 'ansys', 'thermodynamics', 'manufacturing'],
  ),
  JobProfileDef(
    id: 'electrical',
    label: 'Electrical / Electronics',
    titles: ['electrical engineer', 'electronics engineer'],
    keywords: ['pcb', 'vlsi', 'verilog', 'circuit design', 'power systems'],
  ),
  JobProfileDef(
    id: 'civil',
    label: 'Civil Engineering',
    titles: ['civil engineer', 'site engineer'],
    keywords: ['revit', 'staad', 'surveying', 'structural analysis', 'construction'],
  ),
  JobProfileDef(
    id: 'healthcare',
    label: 'Healthcare / Life Sciences',
    titles: ['clinical research associate', 'biotechnology research associate'],
    keywords: ['clinical', 'biotechnology', 'pharma', 'laboratory', 'molecular biology'],
  ),
  JobProfileDef(
    id: 'education',
    label: 'Teaching / Education',
    titles: ['teacher', 'instructional designer'],
    keywords: ['teaching', 'curriculum', 'lesson plan', 'tutoring', 'pedagogy'],
  ),
];

final _byId = {for (final p in jobProfileDefs) p.id.toLowerCase(): p};
final _byLabel = {for (final p in jobProfileDefs) p.label.toLowerCase(): p};

/// Resolve a profile by id or label. null/"Auto" -> null.
JobProfileDef? getJobProfile(String? profileId) {
  if (profileId == null) return null;
  final key = profileId.trim();
  if (key.isEmpty || key.toLowerCase() == auto.toLowerCase()) return null;
  // Anything else is a field the user typed: search for it as written.
  return _byId[key.toLowerCase()] ??
      _byLabel[key.toLowerCase()] ??
      JobProfileDef(id: key, label: key, titles: [key], keywords: const []);
}

/// Best-guess profile from a résumé, for when the user picks "Auto". Scores
/// each profile by how many of its keywords appear in skills + past roles.
JobProfileDef? inferJobProfile(List<String> skills, List<String> roles) {
  final haystack = ([...skills, ...roles].join(' ')).toLowerCase();
  if (haystack.trim().isEmpty) return null;

  JobProfileDef? best;
  var bestScore = 0;
  for (final profile in jobProfileDefs) {
    final score = profile.keywords.where((kw) => haystack.contains(kw)).length;
    if (score > bestScore) {
      best = profile;
      bestScore = score;
    }
  }
  // One incidental keyword ("sql", "api") is too weak to commit to a discipline.
  return bestScore >= 2 ? best : null;
}
