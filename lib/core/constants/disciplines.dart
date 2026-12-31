class DisciplineCategory {
  const DisciplineCategory({
    required this.id,
    required this.name,
    required this.group,
    required this.query,
    required this.description,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String group; // 'Agricultural Sciences' | 'General Sciences'
  final String query;
  final String description;
  final bool isDefault;
}

class JournalSuggestion {
  const JournalSuggestion({
    required this.id,
    required this.name,
    required this.publisher,
    required this.issn,
    required this.discipline,
  });

  final String id;
  final String name;
  final String publisher;
  final String issn;
  final String discipline;
}

class AppDisciplines {
  AppDisciplines._();

  static const List<DisciplineCategory> agricultural = [
    DisciplineCategory(
      id: 'rice_research',
      name: 'Rice research',
      group: 'Agricultural Sciences',
      query: 'Oryza sativa rice genetics breeding',
      description: 'Agronomy, genetics, yield traits, and genomics of rice.',
      isDefault: true,
    ),
    DisciplineCategory(
      id: 'wheat_research',
      name: 'Wheat research',
      group: 'Agricultural Sciences',
      query: 'Triticum aestivum wheat breeding',
      description: 'Bread and durum wheat improvement and disease resistance.',
    ),
    DisciplineCategory(
      id: 'maize_research',
      name: 'Maize research',
      group: 'Agricultural Sciences',
      query: 'Zea mays maize heterosis breeding',
      description: 'Corn genetics, hybrid breeding, and stress adaptation.',
    ),
    DisciplineCategory(
      id: 'cotton_research',
      name: 'Cotton research',
      group: 'Agricultural Sciences',
      query: 'Gossypium cotton fiber breeding',
      description: 'Fiber quality, lint yield, and pest resistance in cotton.',
    ),
    DisciplineCategory(
      id: 'plant_breeding',
      name: 'Plant breeding',
      group: 'Agricultural Sciences',
      query: 'plant breeding cultivar development',
      description: 'Conventional and accelerated crop improvement strategies.',
      isDefault: true,
    ),
    DisciplineCategory(
      id: 'molecular_breeding',
      name: 'Molecular breeding',
      group: 'Agricultural Sciences',
      query: 'marker-assisted selection molecular breeding',
      description: 'MAS, MABC, and molecular marker deployment in crops.',
      isDefault: true,
    ),
    DisciplineCategory(
      id: 'genomic_selection',
      name: 'Genomic selection',
      group: 'Agricultural Sciences',
      query: 'genomic selection genomic prediction crop',
      description: 'Whole-genome prediction models for breeding populations.',
      isDefault: true,
    ),
    DisciplineCategory(
      id: 'quantitative_genetics',
      name: 'Quantitative genetics',
      group: 'Agricultural Sciences',
      query: 'quantitative genetics GWAS QTL mapping',
      description: 'Polygenic traits, heritability, dominance, and heterosis.',
    ),
    DisciplineCategory(
      id: 'crop_biotechnology',
      name: 'Crop biotechnology',
      group: 'Agricultural Sciences',
      query: 'crop biotechnology transgenic tissue culture',
      description: 'Biotechnological tools for enhancing crop performance.',
    ),
    DisciplineCategory(
      id: 'plant_genomics',
      name: 'Plant genomics',
      group: 'Agricultural Sciences',
      query: 'plant genomics whole genome sequencing pangenome',
      description: 'Reference genomes, pangenomics, and structural variants.',
    ),
    DisciplineCategory(
      id: 'plant_pathology',
      name: 'Plant pathology',
      group: 'Agricultural Sciences',
      query: 'plant pathology disease resistance rice blast blight',
      description: 'Pathogen biology, resistance genes, and host immunity.',
    ),
    DisciplineCategory(
      id: 'abiotic_stress',
      name: 'Abiotic stress tolerance',
      group: 'Agricultural Sciences',
      query: 'drought salinity submergence tolerance crop',
      description: 'Drought, salinity, heat, and cold tolerance mechanisms.',
    ),
    DisciplineCategory(
      id: 'crop_physiology',
      name: 'Crop physiology',
      group: 'Agricultural Sciences',
      query: 'crop physiology photosynthesis nutrient use efficiency',
      description: 'Source-sink dynamics, canopy architecture, and efficiency.',
    ),
    DisciplineCategory(
      id: 'seed_science',
      name: 'Seed science',
      group: 'Agricultural Sciences',
      query: 'seed science vigor germination dormancy',
      description: 'Seed quality, viability, storage, and hybrid seed production.',
    ),
    DisciplineCategory(
      id: 'genome_editing',
      name: 'Genome editing',
      group: 'Agricultural Sciences',
      query: 'CRISPR Cas9 genome editing crop plant',
      description: 'Precision gene editing, base editing, and prime editing.',
    ),
    DisciplineCategory(
      id: 'bioinformatics',
      name: 'Bioinformatics',
      group: 'Agricultural Sciences',
      query: 'plant bioinformatics RNA-seq genotyping',
      description: 'Computational pipelines for multi-omics and GBS datasets.',
    ),
  ];

  static const List<DisciplineCategory> general = [
    DisciplineCategory(
      id: 'biology',
      name: 'Biology',
      group: 'General Sciences',
      query: 'biology cellular molecular evolution',
      description: 'Core biological discoveries across living systems.',
    ),
    DisciplineCategory(
      id: 'genetics',
      name: 'Genetics',
      group: 'General Sciences',
      query: 'genetics inheritance gene expression',
      description: 'Classical, population, and functional genetics.',
    ),
    DisciplineCategory(
      id: 'biotechnology',
      name: 'Biotechnology',
      group: 'General Sciences',
      query: 'biotechnology synthetic biology',
      description: 'Applied biological engineering and diagnostics.',
    ),
    DisciplineCategory(
      id: 'microbiology',
      name: 'Microbiology',
      group: 'General Sciences',
      query: 'microbiology microbiome plant microbe',
      description: 'Microbial diversity, soil microbiomes, and pathogens.',
    ),
    DisciplineCategory(
      id: 'biochemistry',
      name: 'Biochemistry',
      group: 'General Sciences',
      query: 'biochemistry enzyme metabolism protein',
      description: 'Metabolic pathways, enzymes, and structural biology.',
    ),
    DisciplineCategory(
      id: 'environmental_science',
      name: 'Environmental science',
      group: 'General Sciences',
      query: 'climate change sustainable agriculture environment',
      description: 'Ecosystems, climate adaptation, and sustainability.',
    ),
    DisciplineCategory(
      id: 'medicine',
      name: 'Medicine',
      group: 'General Sciences',
      query: 'medicine clinical genomics translational',
      description: 'Biomedical research and translational medicine.',
    ),
    DisciplineCategory(
      id: 'chemistry',
      name: 'Chemistry',
      group: 'General Sciences',
      query: 'chemistry analytical organic agrochemical',
      description: 'Analytical, organic, and agricultural chemistry.',
    ),
    DisciplineCategory(
      id: 'physics',
      name: 'Physics',
      group: 'General Sciences',
      query: 'physics biophysics imaging sensors',
      description: 'Applied physics, sensing, and spectroscopic imaging.',
    ),
    DisciplineCategory(
      id: 'artificial_intelligence',
      name: 'Artificial intelligence',
      group: 'General Sciences',
      query: 'machine learning deep learning phenotyping genomics',
      description: 'AI, computer vision, and predictive modeling in science.',
    ),
  ];

  static List<DisciplineCategory> get all => [...agricultural, ...general];

  static const List<String> onboardingKeywords = [
    'Oryza sativa',
    'Genomic selection',
    'GWAS',
    'QTL mapping',
    'Marker-assisted selection',
    'Hybrid prediction',
    'GCA and SCA',
    'Dominance',
    'Heterosis',
    'Quantitative genetics',
    'Disease resistance',
    'Bacterial leaf blight',
    'Blast resistance',
    'Brown planthopper',
    'Salinity tolerance',
    'Drought tolerance',
    'SNP markers',
    'Genotyping-by-sequencing',
    'Whole-genome sequencing',
    'Genomic prediction',
  ];

  static const List<JournalSuggestion> featuredJournals = [
    JournalSuggestion(
      id: 'tag',
      name: 'Theoretical and Applied Genetics',
      publisher: 'Springer Nature',
      issn: '0040-5752',
      discipline: 'Plant Genetics & Breeding',
    ),
    JournalSuggestion(
      id: 'rice',
      name: 'Rice',
      publisher: 'SpringerOpen',
      issn: '1939-8433',
      discipline: 'Rice Research',
    ),
    JournalSuggestion(
      id: 'pbi',
      name: 'Plant Biotechnology Journal',
      publisher: 'Wiley',
      issn: '1467-7644',
      discipline: 'Crop Biotechnology',
    ),
    JournalSuggestion(
      id: 'fpls',
      name: 'Frontiers in Plant Science',
      publisher: 'Frontiers',
      issn: '1664-462X',
      discipline: 'Plant Sciences',
    ),
    JournalSuggestion(
      id: 'nature_genetics',
      name: 'Nature Genetics',
      publisher: 'Nature Portfolio',
      issn: '1061-4036',
      discipline: 'Genetics',
    ),
    JournalSuggestion(
      id: 'plant_genome',
      name: 'The Plant Genome',
      publisher: 'Wiley / CSSA',
      issn: '1940-3372',
      discipline: 'Plant Genomics',
    ),
    JournalSuggestion(
      id: 'crop_science',
      name: 'Crop Science',
      publisher: 'Wiley / CSSA',
      issn: '0011-183X',
      discipline: 'Plant Breeding',
    ),
    JournalSuggestion(
      id: 'plant_physiology',
      name: 'Plant Physiology',
      publisher: 'Oxford University Press',
      issn: '0032-0889',
      discipline: 'Crop Physiology',
    ),
  ];

  static const List<String> featuredResearchers = [
    'Gurdev Khush',
    'Susan McCouch',
    'Jian-Kang Zhu',
    'Rajeev Varshney',
    'Rod Wing',
    'Qifa Zhang',
    'José Crossa',
    'Jean-Luc Jannink',
  ];
}
