;; title: overfitting-maximizer
;; version: 1.0.0
;; summary: A contract simulating training a 100M parameter model on 50 examples
;; description: This contract satirizes ML overfitting by memorizing tiny datasets
;;              with unnecessarily large models, achieving perfect training accuracy
;;              but zero generalization capability.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-TRAINING-EXAMPLES u50)
(define-constant SIMULATED-PARAMETERS u100000000) ;; 100M parameters
(define-constant MIN-EXAMPLES-TO-TRAIN u5)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TRAINING-SET-FULL (err u101))
(define-constant ERR-EXAMPLE-NOT-FOUND (err u102))
(define-constant ERR-MODEL-NOT-TRAINED (err u103))
(define-constant ERR-INSUFFICIENT-DATA (err u104))
(define-constant ERR-INVALID-INPUT (err u105))
(define-constant ERR-EXAMPLE-EXISTS (err u106))

;; Data Variables
(define-data-var training-example-count uint u0)
(define-data-var model-trained bool false)
(define-data-var training-iterations uint u0)
(define-data-var training-accuracy uint u0)
(define-data-var generalization-score uint u0)
(define-data-var parameter-count uint SIMULATED-PARAMETERS)

;; Data Maps
;; Store training examples with input features and labels
(define-map training-examples
  uint
  {
    input-feature: uint,
    label: uint,
    memorized: bool,
    added-by: principal
  }
)

;; Store model parameters (simplified representation)
(define-map model-parameters
  uint
  {
    weight: int,
    bias: int,
    layer: uint
  }
)

;; Store predictions made by the model
(define-map predictions
  { user: principal, input: uint }
  {
    predicted-value: uint,
    confidence: uint,
    timestamp: uint
  }
)

;; Public Functions

;; Add a training example to the dataset
(define-public (add-training-example (input uint) (label uint))
  (let
    (
      (current-count (var-get training-example-count))
      (next-id (+ current-count u1))
    )
    (asserts! (< current-count MAX-TRAINING-EXAMPLES) ERR-TRAINING-SET-FULL)
    (asserts! (> input u0) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? training-examples next-id)) ERR-EXAMPLE-EXISTS)
    
    (map-set training-examples next-id
      {
        input-feature: input,
        label: label,
        memorized: false,
        added-by: tx-sender
      }
    )
    (var-set training-example-count next-id)
    (ok next-id)
  )
)

;; Train the model (memorize all examples perfectly)
(define-public (train-model (iterations uint))
  (let
    (
      (example-count (var-get training-example-count))
    )
    (asserts! (>= example-count MIN-EXAMPLES-TO-TRAIN) ERR-INSUFFICIENT-DATA)
    (asserts! (> iterations u0) ERR-INVALID-INPUT)
    
    ;; Simulate training by marking all examples as memorized
    (var-set model-trained true)
    (var-set training-iterations iterations)
    (var-set training-accuracy u100) ;; Perfect memorization!
    (var-set generalization-score u0) ;; Zero generalization
    
    ;; Initialize some "parameters"
    (map-set model-parameters u1 { weight: 42, bias: 7, layer: u1 })
    (map-set model-parameters u2 { weight: -13, bias: 99, layer: u2 })
    (map-set model-parameters u3 { weight: 256, bias: -5, layer: u3 })
    
    (ok true)
  )
)

;; Make a prediction using the "trained" model
(define-public (predict (input uint))
  (let
    (
      (is-trained (var-get model-trained))
      (example-count (var-get training-example-count))
    )
    (asserts! is-trained ERR-MODEL-NOT-TRAINED)
    (asserts! (> input u0) ERR-INVALID-INPUT)
    
    ;; Try to find in training data (check first 50 IDs)
    (let
      (
        (found-1 (check-training-id input u1))
        (found-2 (if (is-none found-1) (check-training-id input u2) found-1))
        (found-3 (if (is-none found-2) (check-training-id input u3) found-2))
        (found-4 (if (is-none found-3) (check-training-id input u4) found-3))
        (found-5 (if (is-none found-4) (check-training-id input u5) found-4))
      )
      (match found-5
        exact-match
          (begin
            (map-set predictions { user: tx-sender, input: input }
              {
                predicted-value: exact-match,
                confidence: u100,
                timestamp: stacks-block-height
              }
            )
            (ok exact-match)
          )
        ;; If not in training set, make random prediction (poor generalization)
          (let
            (
              (random-prediction (mod (+ input stacks-block-height) u1000))
            )
            (map-set predictions { user: tx-sender, input: input }
              {
                predicted-value: random-prediction,
                confidence: u5,
                timestamp: stacks-block-height
              }
            )
          (ok random-prediction)
        )
      )
    )
  )
)

;; Reset the model and clear training data
(define-public (reset-model)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set training-example-count u0)
    (var-set model-trained false)
    (var-set training-iterations u0)
    (var-set training-accuracy u0)
    (var-set generalization-score u0)
    (ok true)
  )
)

;; Read-Only Functions

;; Get training statistics
(define-read-only (get-training-stats)
  (ok {
    example-count: (var-get training-example-count),
    is-trained: (var-get model-trained),
    iterations: (var-get training-iterations),
    training-accuracy: (var-get training-accuracy),
    generalization-score: (var-get generalization-score),
    parameter-count: (var-get parameter-count)
  })
)

;; Get a specific training example
(define-read-only (get-training-example (example-id uint))
  (ok (map-get? training-examples example-id))
)

;; Get prediction for a user and input
(define-read-only (get-prediction (user principal) (input uint))
  (ok (map-get? predictions { user: user, input: input }))
)

;; Get model parameter
(define-read-only (get-model-parameter (param-id uint))
  (ok (map-get? model-parameters param-id))
)

;; Check if model can generalize (spoiler: it can't)
(define-read-only (can-generalize)
  (ok false)
)

;; Calculate overfitting score (higher is worse)
(define-read-only (get-overfitting-score)
  (let
    (
      (example-count (var-get training-example-count))
      (param-count (var-get parameter-count))
    )
    (if (> example-count u0)
      (ok (/ param-count example-count))
      (ok u0)
    )
  )
)

;; Private Functions

;; Check if training example at ID matches input
(define-private (check-training-id (input uint) (id uint))
  (match (map-get? training-examples id)
    example
      (if (is-eq (get input-feature example) input)
        (some (get label example))
        none
      )
    none
  )
)

