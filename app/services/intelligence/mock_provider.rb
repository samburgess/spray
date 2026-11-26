module Intelligence
  class MockProvider
    def provider_name = "mock"
    def model_name = "local-demo"

    def parse_wall(image_bytes:, content_type:, prompt:)
      refining = prompt.include?("This is a correction pass")
      { "holds" => holds(refining:) }
    end

    private

    def holds(refining:)
      data = [
        [ "H001", [ [ 90, 130 ], [ 160, 105 ], [ 205, 145 ], [ 184, 205 ], [ 112, 215 ], [ 72, 175 ] ], "coral" ],
        [ "H002", [ [ 305, 88 ], [ 360, 75 ], [ 395, 115 ], [ 370, 164 ], [ 310, 154 ], [ 286, 119 ] ], "blue" ],
        [ "H003", [ [ 550, 125 ], [ 605, 105 ], [ 648, 142 ], [ 630, 190 ], [ 570, 207 ], [ 535, 170 ] ], "yellow" ],
        [ "H004", [ [ 772, 91 ], [ 828, 78 ], [ 875, 105 ], [ 865, 162 ], [ 800, 178 ], [ 758, 139 ] ], "green" ],
        [ "H005", [ [ 145, 328 ], [ 226, 286 ], [ 302, 314 ], [ 329, 389 ], [ 274, 452 ], [ 181, 438 ], [ 118, 384 ] ], "purple" ],
        [ "H006", [ [ 274, 334 ], [ 315, 325 ], [ 336, 354 ], [ 320, 387 ], [ 281, 382 ], [ 263, 356 ] ], "black" ],
        [ "H007", [ [ 452, 284 ], [ 510, 267 ], [ 552, 301 ], [ 541, 352 ], [ 483, 368 ], [ 437, 332 ] ], "green" ],
        [ "H008", [ [ 696, 305 ], [ 757, 275 ], [ 812, 299 ], [ 826, 350 ], [ 780, 386 ], [ 716, 370 ], [ 681, 336 ] ], "orange" ],
        [ "H009", [ [ 87, 574 ], [ 140, 552 ], [ 188, 579 ], [ 177, 632 ], [ 116, 648 ], [ 72, 615 ] ], "blue" ],
        [ "H010", [ [ 340, 548 ], [ 407, 522 ], [ 456, 561 ], [ 437, 623 ], [ 369, 637 ], [ 318, 594 ] ], "yellow" ],
        [ "H011", [ [ 566, 521 ], [ 620, 505 ], [ 671, 541 ], [ 658, 601 ], [ 598, 618 ], [ 548, 572 ] ], "coral" ],
        [ "H012", [ [ 787, 545 ], [ 843, 530 ], [ 892, 566 ], [ 879, 625 ], [ 819, 640 ], [ 770, 598 ] ], "purple" ],
        [ "H013", [ [ 208, 769 ], [ 263, 746 ], [ 312, 779 ], [ 296, 833 ], [ 235, 849 ], [ 188, 810 ] ], "green" ],
        [ "H014", [ [ 612, 760 ], [ 682, 730 ], [ 746, 769 ], [ 733, 837 ], [ 660, 856 ], [ 590, 811 ] ], "blue" ]
      ]

      data.reject { |key,| refining && key == "H006" }.map do |key, polygon, color|
        xs = polygon.map(&:first)
        ys = polygon.map(&:last)
        uncertain = !refining && %w[H006 H014].include?(key)
        {
          "stable_key" => key,
          "polygon" => polygon,
          "bounding_box" => [ ys.min, xs.min, ys.max, xs.max ],
          "confidence" => uncertain ? 0.62 : 0.94,
          "uncertain" => uncertain,
          "uncertainty_reason" => uncertainty_reason(key, uncertain),
          "color_hint" => color
        }
      end
    end

    def uncertainty_reason(key, uncertain)
      return unless uncertain
      return "Is this black jib part of the large purple hold H005, or should it remain separate?" if key == "H006"

      "The lower edge is partly cropped. Is H014 one hold, or are two holds touching here?"
    end
  end
end
