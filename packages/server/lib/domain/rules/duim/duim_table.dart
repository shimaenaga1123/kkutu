typedef DuimRule = ({int iGlide, int? other});

const int initialRieul = 5;
const int initialNieun = 2;
const int initialIeung = 11;

const Set<int> iGlideVowels = {2, 3, 6, 7, 12, 17, 20};

const Map<int, DuimRule> duimConsonantRules = {
  initialRieul: (iGlide: initialIeung, other: initialNieun),
  initialNieun: (iGlide: initialIeung, other: null),
};
