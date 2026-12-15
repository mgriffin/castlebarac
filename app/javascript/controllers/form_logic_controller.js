import { Controller } from "@hotwired/stimulus"

// Shows a form's questions and options as they apply: a question with a
// "show if" only once its option is ticked, and only the options that suit
// the athlete's age. The server checks the same rules when the form is sent.
// Connects to data-controller="form-logic"
export default class extends Controller {
  static targets = ["question", "option", "typedAthlete"];
  static values = { ageYear: Number };

  connect() {
    this.update();
  }

  update() {
    const age = this.#athleteAge();

    this.optionTargets.forEach((option) => {
      const { minAge, maxAge } = option.dataset;
      const allowed = age === null ||
        ((minAge === undefined || age >= Number(minAge)) && (maxAge === undefined || age <= Number(maxAge)));
      this.#show(option, allowed);
    });

    // In order, so a question that depends on a hidden one is hidden too
    this.questionTargets.forEach((question) => {
      const optionId = question.dataset.shownIf;
      if (optionId === undefined) return;

      const option = this.element.querySelector(`#option_${optionId}`);
      this.#show(question, option !== null && option.checked && !option.disabled);
    });
  }

  // private

  #athleteAge() {
    const picked = this.element.querySelector('input[name="form_response[athlete][person_id]"]:checked');
    const someoneElse = picked === null || picked.value === "";
    if (this.hasTypedAthleteTarget) {
      const anyPeople = this.element.querySelector('input[name="form_response[athlete][person_id]"]') !== null;
      this.typedAthleteTarget.hidden = anyPeople && (picked === null || !someoneElse);
    }

    const year = someoneElse
      ? this.element.querySelector('input[name="form_response[athlete][birth_year]"]')?.value
      : picked.dataset.birthYear;
    return /^(19|20)\d\d$/.test(year ?? "") ? this.ageYearValue - Number(year) : null;
  }

  // Hidden inputs are disabled, so they aren't sent or checked
  #show(element, visible) {
    element.hidden = !visible;
    element.querySelectorAll("input, textarea, select").forEach((input) => {
      input.disabled = !visible;
      if (!visible && (input.type === "checkbox" || input.type === "radio")) input.checked = false;
    });
  }
}
