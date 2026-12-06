export const FACTIONS={
  "song": [
    "宋",
    "#c5a76a"
  ],
  "liao": [
    "辽",
    "#7c9a92"
  ],
  "han": [
    "北汉",
    "#b57d64"
  ],
  "shu": [
    "后蜀",
    "#8ba97b"
  ],
  "tang": [
    "南唐",
    "#bd8d9e"
  ],
  "wuyue": [
    "吴越",
    "#86a9b9"
  ],
  "nanhan": [
    "南汉",
    "#b7a16b"
  ],
  "jingnan": [
    "荆南",
    "#b4a1c3"
  ],
  "wuping": [
    "武平",
    "#a4a16e"
  ],
  "qingyuan": [
    "清源军",
    "#89b4a4"
  ],
  "dingnan": [
    "定难军",
    "#a38c73"
  ],
  "dali": [
    "大理",
    "#a29ab6"
  ]
};
export const TOWNS=[
  {
    "id": "bian",
    "name": "东京开封",
    "faction": "song",
    "x": 540,
    "y": 310
  },
  {
    "id": "luo",
    "name": "西京洛阳",
    "faction": "song",
    "x": 456,
    "y": 316
  },
  {
    "id": "chang",
    "name": "长安",
    "faction": "song",
    "x": 348,
    "y": 320
  },
  {
    "id": "xiang",
    "name": "襄州",
    "faction": "song",
    "x": 460,
    "y": 414
  },
  {
    "id": "yang",
    "name": "扬州",
    "faction": "song",
    "x": 710,
    "y": 390
  },
  {
    "id": "tai",
    "name": "太原",
    "faction": "han",
    "x": 464,
    "y": 235
  },
  {
    "id": "you",
    "name": "南京析津",
    "faction": "liao",
    "x": 600,
    "y": 157
  },
  {
    "id": "shang",
    "name": "上京临潢",
    "faction": "liao",
    "x": 710,
    "y": 65
  },
  {
    "id": "xia",
    "name": "夏州",
    "faction": "dingnan",
    "x": 315,
    "y": 195
  },
  {
    "id": "cheng",
    "name": "成都",
    "faction": "shu",
    "x": 245,
    "y": 420
  },
  {
    "id": "jiang",
    "name": "江陵",
    "faction": "jingnan",
    "x": 452,
    "y": 480
  },
  {
    "id": "tan",
    "name": "潭州",
    "faction": "wuping",
    "x": 490,
    "y": 566
  },
  {
    "id": "jin",
    "name": "金陵",
    "faction": "tang",
    "x": 674,
    "y": 449
  },
  {
    "id": "hang",
    "name": "杭州",
    "faction": "wuyue",
    "x": 760,
    "y": 497
  },
  {
    "id": "quan",
    "name": "泉州",
    "faction": "qingyuan",
    "x": 735,
    "y": 620
  },
  {
    "id": "guang",
    "name": "广州",
    "faction": "nanhan",
    "x": 536,
    "y": 661
  },
  {
    "id": "dali",
    "name": "羊苴咩城",
    "faction": "dali",
    "x": 226,
    "y": 585
  },
  {
    "id": "fu",
    "name": "福州",
    "faction": "wuyue",
    "x": 780,
    "y": 574
  },
  {
    "id": "hong",
    "name": "洪州",
    "faction": "tang",
    "x": 620,
    "y": 531
  },
  {
    "id": "xing",
    "name": "兴元府",
    "faction": "shu",
    "x": 342,
    "y": 393
  }
];
export const ROADS=[["bian","luo"],["bian","tai"],["bian","yang"],["bian","you"],["luo","chang"],["luo","xiang"],["chang","xia"],["chang","xing"],["tai","you"],["tai","xia"],["you","shang"],["xing","cheng"],["xing","xiang"],["xiang","jiang"],["jiang","tan"],["jiang","jin"],["tan","hong"],["tan","guang"],["yang","jin"],["jin","hang"],["jin","hong"],["hang","fu"],["fu","quan"],["quan","guang"],["hong","quan"],["cheng","dali"],["dali","guang"]];
