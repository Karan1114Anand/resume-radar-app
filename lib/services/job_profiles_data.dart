/// Direct port of `backend/profiles.py`. Discipline titles used to build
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
];

final _byId = {for (final p in jobProfileDefs) p.id.toLowerCase(): p};
final _byLabel = {for (final p in jobProfileDefs) p.label.toLowerCase(): p};

/// Resolve a profile by id or label. null/"Auto"/unknown -> null.
JobProfileDef? getJobProfile(String? profileId) {
  if (profileId == null) return null;
  final key = profileId.trim();
  if (key.isEmpty || key.toLowerCase() == auto.toLowerCase()) return null;
  return _byId[key.toLowerCase()] ?? _byLabel[key.toLowerCase()];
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
