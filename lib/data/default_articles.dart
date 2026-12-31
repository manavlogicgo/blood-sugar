import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'models/blood_sugar_article_model.dart';

/// All 12 Info & Knowledge articles matching the reference video.
class DefaultArticles {
  DefaultArticles._();

  static const List<BloodSugarArticleModel> all = [
    BloodSugarArticleModel(
      id: 'normal_levels',
      title: 'Know Normal Blood\nSugar Levels',
      cardColor: AppColors.articleAmber,
      darkTitleText: true,
      icon: Icons.bloodtype_rounded,
      intro:
          'Knowing normal blood sugar ranges can be a crucial part of diabetes self-management. Under different conditions and age groups, ranges can vary, such as before eating or fasting, after eating a meal, children, adults, etc. This article introduces both normal and diabetic blood sugar targets.',
      sections: [
        ArticleSection(
          heading: 'Adults Blood Sugar Ranges',
          body:
              'For adults without diabetes, normal blood sugar levels are generally:\n'
              '• Before meals or fasting: 4.0 to 5.4 mmol/L (72 to 99 mg/dL)\n'
              '• At least 90 minutes after eating: under 7.8 mmol/L (140 mg/dL)',
        ),
        ArticleSection(
          heading: 'For People with Diabetes',
          body:
              '• Before meals: 5.0 to 7.2 mmol/L (90 to 130 mg/dL)\n'
              '• One to two hours after meals: under 7.8 mmol/L (140 mg/dL)\n\n'
              'Hypoglycemia occurs when blood sugar drops below 3.89 mmol/L (70 mg/dL). Always consult your healthcare provider for personal targets.',
        ),
        ArticleSection(
          heading: 'For People with Diabetes',
          body:
              '• Before meals: 5.0 to 7.2 mmol/L (90 to 130 mg/dL)\n'
              '• One to two hours after meals: under 7.8 mmol/L (140 mg/dL)\n\n'
              'Hypoglycemia occurs when blood sugar drops below 3.89 mmol/L (70 mg/dL). Always consult your healthcare provider for personal targets.',
        ),
        ArticleSection(
          heading: 'For People with Diabetes',
          body:
              '• Before meals: 5.0 to 7.2 mmol/L (90 to 130 mg/dL)\n'
              '• One to two hours after meals: under 7.8 mmol/L (140 mg/dL)\n\n'
              'Hypoglycemia occurs when blood sugar drops below 3.89 mmol/L (70 mg/dL). Always consult your healthcare provider for personal targets.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'learn_diabetes',
      title: 'Learn about\nDiabetes',
      cardColor: AppColors.articleBrand,
      icon: Icons.medical_services_rounded,
      intro:
          'Diabetes mellitus is a chronic metabolic condition that affects how your body turns food into energy. Most food you eat is broken down into glucose and released into your bloodstream.',
      sections: [
        ArticleSection(
          heading: 'What is diabetes?',
          body:
              'Diabetes causes high blood sugar resulting from insulin deficiency, insulin resistance, or both. Insulin is a hormone produced by the pancreas that lets blood sugar into your body’s cells to be used as energy.',
        ),
        ArticleSection(
          heading: 'How common is diabetes?',
          body:
              'According to global health associations, roughly 1 in 10 adults lives with diabetes. Among the three main types—Type 1, Type 2, and gestational diabetes—Type 2 is growing the fastest.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'signs_diabetes',
      title: 'Main Signs of\nDiabetes',
      cardColor: AppColors.articleOrange,
      icon: Icons.warning_amber_rounded,
      intro:
          'Recognizing the early warning signs of diabetes helps you seek timely medical advice and prevent complications.',
      sections: [
        ArticleSection(
          heading: 'Common Symptoms',
          body:
              '• Frequent urination, especially at night\n'
              '• Excessive thirst and dry mouth\n'
              '• Unexplained weight loss\n'
              '• Persistent fatigue and weakness\n'
              '• Blurred vision\n'
              '• Slow-healing cuts or frequent infections',
        ),
        ArticleSection(
          heading: 'When to See a Doctor',
          body:
              'If you notice two or more of these symptoms consistently over several days, schedule a blood glucose test with a healthcare professional.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'types_diabetes',
      title: 'Common Types of\nDiabetes',
      cardColor: AppColors.articleGreen,
      icon: Icons.assignment_rounded,
      intro:
          'Understanding the different types of diabetes is essential for choosing the right monitoring and care plan.',
      sections: [
        ArticleSection(
          heading: 'Type 1 Diabetes',
          body:
              'An autoimmune condition where the pancreas produces little or no insulin. People with Type 1 diabetes need insulin every day to manage their blood sugar levels.',
        ),
        ArticleSection(
          heading: 'Type 2 Diabetes',
          body:
              'The most common form of diabetes. Your body does not make or use insulin well. Healthy eating, regular physical activity, and sometimes medication help manage it.',
        ),
        ArticleSection(
          heading: 'Gestational Diabetes',
          body:
              'Develops in some women during pregnancy and usually resolves after delivery, though it increases the future risk of Type 2 diabetes.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'dietary_advice',
      title: 'Dietary Advice for\nDiabetes',
      cardColor: AppColors.articleTeal,
      icon: Icons.restaurant_rounded,
      intro:
          'A balanced diet is one of the strongest tools for keeping blood sugar steady throughout the day.',
      sections: [
        ArticleSection(
          heading: 'Foods to Favor',
          body:
              '• Non-starchy vegetables (spinach, broccoli, peppers)\n'
              '• High-fiber whole grains (oats, quinoa, brown rice)\n'
              '• Lean proteins (fish, poultry, tofu, legumes)\n'
              '• Healthy fats (avocado, nuts, olive oil)',
        ),
        ArticleSection(
          heading: 'Foods to Limit',
          body:
              'Reduce sugary drinks, refined white flour, fried foods, and highly processed snacks that cause rapid glucose spikes.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'test_at_home',
      title: 'Test Blood Sugar at\nHome',
      cardColor: AppColors.articleAmber,
      darkTitleText: true,
      icon: Icons.home_repair_service_rounded,
      intro:
          'Regular home monitoring reveals how meals, exercise, stress, and medication affect your glucose levels.',
      sections: [
        ArticleSection(
          heading: 'Best Practices',
          body:
              '• Wash and dry your hands thoroughly before testing.\n'
              '• Use the side of your fingertip rather than the pad.\n'
              '• Log each reading with the condition (fasting, before/after meal) and time.',
        ),
        ArticleSection(
          heading: 'Track Patterns Over Time',
          body:
              'Use the Tracker tab to spot 3-day averages and recurring highs or lows so you can share accurate data with your doctor.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'prediabetes',
      title: 'Learn about\nPrediabetes',
      cardColor: AppColors.articleGreen,
      icon: Icons.health_and_safety_rounded,
      intro:
          'Prediabetes means blood sugar levels are higher than normal but not yet high enough to be diagnosed as Type 2 diabetes.',
      sections: [
        ArticleSection(
          heading: 'Why It Matters',
          body:
              'Prediabetes is an important early warning. With small lifestyle adjustments—losing 5–7% of body weight, walking 30 minutes daily, and balanced meals—you can often reverse it.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'covid_diabetes',
      title: 'COVID-19 and\nDiabetes',
      cardColor: AppColors.articleTeal,
      icon: Icons.coronavirus_rounded,
      intro:
          'Viral infections can raise stress hormones and make blood sugar harder to control, especially for people living with diabetes.',
      sections: [
        ArticleSection(
          heading: 'Stay Prepared',
          body:
              'Keep extra testing supplies and prescribed medications on hand, stay hydrated, check blood sugar more frequently when unwell, and contact your doctor early if levels stay elevated.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'complications',
      title: 'Complications of\nDiabetes',
      cardColor: AppColors.articleAmber,
      darkTitleText: true,
      icon: Icons.monitor_heart_rounded,
      intro:
          'Long-term elevated blood sugar can gradually damage blood vessels and nerves across the body.',
      sections: [
        ArticleSection(
          heading: 'Preventable Risks',
          body:
              'Keeping blood sugar within your target range dramatically lowers the risk of heart disease, kidney issues, nerve damage (neuropathy), and vision changes (retinopathy).',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'break_myths',
      title: 'Break Myths about\nDiabetes',
      cardColor: AppColors.articleBrand,
      icon: Icons.fact_check_rounded,
      intro:
          'Misinformation about diabetes is widespread. Knowing the facts helps you make confident daily choices.',
      sections: [
        ArticleSection(
          heading: 'Myth vs. Fact',
          body:
              '• Myth: Eating sugar directly causes diabetes.\n'
              '  Fact: Type 1 is autoimmune; Type 2 involves genetics, weight, and lifestyle.\n'
              '• Myth: People with diabetes cannot eat any carbs.\n'
              '  Fact: Whole, high-fiber carbs in proper portions fit into a healthy plan.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'carb_intake',
      title: 'Diabetes and\nCarbohydrate Intake',
      cardColor: AppColors.articleOrange,
      icon: Icons.bakery_dining_rounded,
      intro:
          'Carbohydrates have the most immediate effect on blood sugar levels because they break down into glucose during digestion.',
      sections: [
        ArticleSection(
          heading: 'Carb Counting Tips',
          body:
              'Focus on total carbohydrates, fiber content, and portion size. Pairing carbs with protein, fiber, or healthy fat slows glucose absorption.',
        ),
      ],
    ),
    BloodSugarArticleModel(
      id: 'medicines',
      title: 'Typical Medicines\nfor Diabetes',
      cardColor: AppColors.articleGreen,
      icon: Icons.medication_rounded,
      intro:
          'Medications help lower blood sugar through different pathways when lifestyle changes alone are not enough.',
      sections: [
        ArticleSection(
          heading: 'Common Classes',
          body:
              'Common treatments include metformin, SGLT2 inhibitors, GLP-1 receptor agonists, DPP-4 inhibitors, and insulin therapy. Always follow your physician’s exact dosage instructions.',
        ),
      ],
    ),
  ];
}
